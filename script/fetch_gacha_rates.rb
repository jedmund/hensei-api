#!/usr/bin/env ruby
# frozen_string_literal: true

# Fetches the game's current draw banner and its published rates, and sends
# them to the API (POST /gacha/banners). Plain Ruby with no gems, so it runs
# anywhere on a schedule, e.g. hourly from cron:
#
#   0 * * * * cd hensei-api && ruby script/fetch_gacha_rates.rb
#
# It remembers when the banner it last read ends and doesn't contact the game
# until then, so most scheduled runs make no requests. That holds when the
# upload fails too: it alerts, and the next check waits for the banner to end
# (run with --force once the problem is fixed). After the banner ends, each
# run checks the game until the next banner is listed.
#
# When the banner has units the catalogue doesn't, the API answers the upload with
# their ids. The script then opens each one's Journal page, at most
# MAX_JOURNAL_PAGES of them and a few seconds apart, and sends it to the API
# (POST <GACHA_RATES_URL>/units), which adds a provisional entry.
#
# It signs in as a spare game account with that account's cookies. To seed
# them, sign the account in to the game in a browser, copy the Cookie request
# header of any game.granbluefantasy.jp request from the Network panel, and run:
#
#   pbpaste | ruby script/fetch_gacha_rates.rb --import-cookies
#
# The cookie file is kept up to date from the game's responses. When the game
# signs the account out, the run fails, and alerts if a webhook is set.
#
# Environment:
#   GBF_UID              the spare account's user id (in the game's request URLs)
#   GBF_COOKIE_FILE      the cookie file (default: tmp/gbf-cookies.json)
#   GACHA_RATES_URL      the API endpoint, e.g. https://api.granblue.team/v1/gacha/banners
#   GACHA_RATES_TOKEN    the API's GACHA_RATES_TOKEN
#   GACHA_ALERT_WEBHOOK  optional Discord webhook for failures
#
# While it waits, each run asks the API (GET <GACHA_RATES_URL>/refetch, not the
# game) whether a curator asked for the banner to be read again from the
# Database; it then checks the game once, as with --force.
#
# Options: --force checks the game and uploads even if the banner hasn't ended
# or changed; --dry-run prints the payload instead of uploading it; --inspect
# IDS opens the Journal pages of those comma-separated ids and prints what the
# game says about each, with one rate-up as the game lists it. It sends nothing
# to the API and doesn't touch the saved state.

require 'date'
require 'json'
require 'net/http'
require 'time'
require 'uri'

class GachaRatesFetcher
  class SignedOut < StandardError; end

  # The game answered with an error status
  class RequestFailed < StandardError
    attr_reader :body

    def initialize(message, body)
      super(message)
      @body = body
    end
  end

  GAME = URI('https://game.granbluefantasy.jp/')
  # "2026/10/9 19:00" in Japanese
  JAPANESE_TIME = %r{\A(?<year>\d{4})/(?<month>\d{1,2})/(?<day>\d{1,2}) (?<hour>\d{1,2}):(?<minute>\d{2})\z}
  # "7 p.m., Oct 9, 2026 (JST)", "6:59 p.m., Oct 12, 2026 (JST)" or
  # "12 noon, Oct 31, 2026 (JST)" in English
  ENGLISH_CLOCK = /(?<hour>\d{1,2})(?::(?<minute>\d{2}))? (?:(?<half>[ap])\.m\.|(?<word>noon|midnight))/
  ENGLISH_TIME = /\A#{ENGLISH_CLOCK.source}, (?<month>[A-Z][a-z]+)\.? (?<day>\d{1,2}), (?<year>\d{4}) \(JST\)\z/
  UNREADABLE_END_WAIT = 24 * 60 * 60
  # The Journal's page and id parameter for each kind of unit
  JOURNAL = { 'weapon' => %w[weapon weapon_id], 'summon' => %w[summon summon_id],
              'character' => %w[npc character_id] }.freeze
  # An id's first digit
  KINDS = { '1' => 'weapon', '2' => 'summon', '3' => 'character' }.freeze
  # What the API reads from a Journal page, as --inspect prints it
  UNIT_FIELDS = %w[name rarity attribute kind specialty_weapon tribe tribe_2 series_id series_name max_level default_hp
                   default_attack max_hp max_attack npc_id_list].freeze
  MAX_JOURNAL_PAGES = 20
  JOURNAL_DELAY = 2.5
  CHARACTER_STEP = 1000
  # Character ids have the odd gap, so one unused id doesn't end the search
  CHARACTER_MISSES = 2
  USER_AGENT = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) ' \
               'Chrome/141.0.0.0 Safari/537.36'

  def initialize(env = ENV, force: false, dry_run: false)
    @uid = env['GBF_UID'].to_s
    @cookie_file = env.fetch('GBF_COOKIE_FILE', File.expand_path('../tmp/gbf-cookies.json', __dir__))
    @state_file = "#{@cookie_file.delete_suffix('.json')}-state.json"
    @api = env['GACHA_RATES_URL']
    @token = env['GACHA_RATES_TOKEN']
    @webhook = env['GACHA_ALERT_WEBHOOK']
    @force = force
    @dry_run = dry_run
  end

  def import_cookies(header)
    pairs = header.to_s.sub(/\A\s*cookie:\s*/i, '').split(';').filter_map do |pair|
      name, value = pair.strip.split('=', 2)
      [name, value] if name.present? && value
    end
    abort 'No cookies found in the input' if pairs.empty?

    # A name can repeat across domains; the game's own copy is kept
    @cookies = pairs.uniq(&:first).to_h
    save_cookies
    puts "Saved #{@cookies.size} cookies to #{@cookie_file}"
  end

  def run
    abort 'Set GBF_UID to the spare account\'s user id' unless @uid.match?(/\A\d+\z/)
    abort 'Set GACHA_RATES_URL and GACHA_RATES_TOKEN' unless @dry_run || (@api && @token)

    state = load_state
    force = @force
    ends_at = state['ends_at'] && Time.iso8601(state['ends_at'])
    if !force && ends_at && Time.now < ends_at
      requested = new_refetch_request(state)
      return puts("Banner #{state['game_id']} runs until #{ends_at.iso8601}") unless requested

      # Recorded before contacting the game, so a failed check isn't retried hourly
      save_state(state.merge('refetched' => requested)) unless @dry_run
      puts "A re-fetch was requested at #{requested}"
      force = true
    end

    @cookies = load_cookies
    version = game_version
    banner = current_banner(version)
    ends_at = banner_end(banner)
    if !force && state['game_id'] == banner['id'] && state['uploaded'] != false
      # The game hasn't listed the next banner yet, or extended this one
      save_state('game_id' => banner['id'], 'ends_at' => ends_at.iso8601)
      puts "Banner #{banner['id']} is unchanged"
      return
    end

    # Recorded before the upload, so a failed upload also waits for the
    # banner to end instead of checking the game again every hour
    save_state('game_id' => banner['id'], 'ends_at' => ends_at.iso8601, 'uploaded' => false) unless @dry_run
    tabs = %w[1 2].to_h { |tab| [tab, rates(version, banner['id'], tab)] }
    payload = { 'banner' => banner.slice('id', 'name', 'times', 'service_start', 'service_end'), 'tabs' => tabs }
    return puts(JSON.pretty_generate(payload)) if @dry_run

    result = upload(payload)
    save_state('game_id' => banner['id'], 'ends_at' => ends_at.iso8601)
    puts "Uploaded banner #{result['game_id']}: #{result['items']} items, #{result['unmatched']} not in the catalogue"
    add_units(version, result)
  rescue SignedOut => e
    fail_with("The spare account is signed out of the game (#{e.message}); seed its cookies again")
  rescue StandardError => e
    fail_with("#{e.class}: #{e.message}#{retry_hint}")
  ensure
    save_cookies if @cookies
  end

  # Prints what the game's Journal says about each id, to check its answers by
  # hand: a unit the account doesn't own, or an id that doesn't exist.
  def inspect_units(ids)
    abort 'Set GBF_UID to the spare account\'s user id' unless @uid.match?(/\A\d+\z/)
    abort 'Give ten-digit ids, separated by commas' unless ids.any? && ids.all? { |id| id.match?(/\A[123]\d{9}\z/) }
    abort "Give at most #{MAX_JOURNAL_PAGES} ids" if ids.size > MAX_JOURNAL_PAGES

    @cookies = load_cookies
    version = game_version
    inspect_banner(version)
    ids.each { |id| inspect_unit(version, id) }
  rescue SignedOut => e
    abort "The spare account is signed out of the game (#{e.message}); seed its cookies again"
  ensure
    save_cookies if @cookies
  end

  private

  def inspect_banner(version)
    list = get_json('gacha/list', version)
    puts "Gacha list: #{list.keys.join(', ')}"
    banner = current_banner(version, list)
    items = rates(version, banner['id'], '1')['appear'].flat_map { |group| group['item'] }
    puts "Banner #{banner['id']}, a rate-up: #{JSON.generate(items.find { |item| item['incidence'].to_s == '1' } || items.first)}"
  end

  def inspect_unit(version, id)
    status, body = journal_response(version, KINDS.fetch(id[0]), id)
    data = parse_unit(body, id)
    return puts("#{id}: not found. #{status}: #{body.to_s[0, 300]}") unless data

    owned = id.start_with?('3') ? !data['user_npc_id'].to_s.empty? : data['num'].to_i.positive?
    puts "#{id}: #{JSON.generate(data.slice(*UNIT_FIELDS).merge('owned' => owned))}"
  end

  # Adds the units the API said it's missing. The banner is already stored, so a
  # failure here alerts and leaves the rest for a curator or the next banner.
  def add_units(version, result)
    missing = result['missing'] || {}
    @journal_pages = 0
    @added = []
    @problems = []
    { 'weapon' => 'weapons', 'summon' => 'summons' }.each do |kind, key|
      Array(missing[key]).each { |id| add_unit(version, kind, id) }
    end
    Array(missing['characters']).each { |walk| add_characters(version, walk) }
  rescue StandardError => e
    (@problems ||= []) << "stopped early: #{e.class}: #{e.message}"
  ensure
    report_units(result)
  end

  # Opens one unit's page and sends it. Returns the API's status for it, or nil
  # when the game has no page for the id or there are no pages left to open.
  def add_unit(version, kind, id)
    data = journal(version, kind, id)
    unless data
      @problems << "no Journal page for #{kind} #{id}" unless kind == 'character'
      return
    end

    unit = upload_unit(kind, data)
    @added << "#{unit['name']} (#{id})" if unit['status'] == 'created'
    unit['status']
  end

  # Walks up the character ids until each weapon waiting for one has it
  def add_characters(version, walk)
    id = walk['next_id'].to_i
    linked = 0
    misses = 0
    while linked < walk['count'].to_i && misses < CHARACTER_MISSES && @journal_pages < MAX_JOURNAL_PAGES
      status = add_unit(version, 'character', id.to_s)
      misses = status ? 0 : misses + 1
      linked += 1 if %w[created linked].include?(status)
      id += CHARACTER_STEP
    end
    @problems << "#{walk['count'].to_i - linked} weapons have no character yet" if linked < walk['count'].to_i
  end

  def report_units(result)
    weapons_and_summons = @added.to_a.count { |unit| unit.match?(/\([12]\d{9}\)\z/) }
    left = result['unmatched'].to_i - weapons_and_summons
    lines = []
    lines << "added #{@added.join(', ')}; check them in the Database" if @added&.any?
    lines << "#{left} items missing from the catalogue" if left.positive?
    lines.concat(@problems.to_a)
    return if lines.empty?

    message = "Banner #{result['game_id']}: #{lines.join('; ')}"
    puts message
    alert(message)
  end

  # A unit's Journal page, or nil when the game doesn't have it
  def journal(version, kind, id)
    return if @journal_pages >= MAX_JOURNAL_PAGES

    @journal_pages += 1
    parse_unit(journal_response(version, kind, id).last, id)
  end

  # [status, body] of a Journal page. The game takes the id in the request's body.
  def journal_response(version, kind, id)
    sleep(JOURNAL_DELAY)
    page, parameter = JOURNAL.fetch(kind)
    body = { 'special_token' => nil, 'user_id' => @uid, 'kind_name' => '0', 'attribute' => '0', 'event_id' => nil,
             'story_id' => nil, parameter => id }
    body['style'] = 1 if kind == 'character'
    ['ok', post(game_uri("archive/#{page}_detail"), JSON.generate(body), headers: json_headers(version))]
  rescue RequestFailed => e
    [e.message, e.body]
  end

  # Only a page about this very id counts; anything else is an id the game lacks
  def parse_unit(body, id)
    data = JSON.parse(body.to_s)
    return unless data.is_a?(Hash)
    raise SignedOut, 'the Journal asked to sign in' if data['auth_status'] == 'require_auth'

    data if data['id'].to_s == id
  rescue JSON::ParserError
    nil
  end

  # The game rejects requests without its current version, which changes at
  # maintenance; its home page carries it
  def game_version
    html = get(GAME, html: true)
    version = html[/"version":\s*"(\d+)"/, 1]
    raise SignedOut, 'no game version on the home page' unless version

    version
  end

  # The 10-part legend banner, or the first one listed
  def current_banner(version, list = get_json('gacha/list', version))
    lineup = list.dig('legend', 'lineup')
    raise 'No legend banners listed' unless lineup.is_a?(Array) && !lineup.empty?

    lineup.find { |entry| entry['times'].to_s == '10' } || lineup.first
  end

  def rates(version, id, tab)
    raise "Invalid banner id #{id.inspect}" unless id.to_s.match?(/\A\d+\z/)

    get_json("gacha/provision_ratio/legend/#{id}/#{tab}", version)
  end

  # Once a banner is recorded, the next check waits for it to end; fixing a
  # failed upload sooner needs a forced run
  def retry_hint
    state = load_state
    return '' unless state['uploaded'] == false

    "; the next check is at #{state['ends_at']}, or run with --force once fixed"
  end

  # When the banner stops being drawn: a minute after its listed end, which is
  # given to the minute ("18:59"). If the time can't be read, a day from now,
  # so an unreadable time doesn't make every run check the game.
  def banner_end(banner)
    text = banner['service_end'].to_s
    read_time(text) || begin
      alert("Couldn't read the banner's end time: #{text.inspect}; checking again in a day")
      warn "Couldn't read the banner's end time: #{text.inspect}"
      Time.now + UNREADABLE_END_WAIT
    end
  end

  def read_time(text)
    parts = text.match(JAPANESE_TIME) || text.match(ENGLISH_TIME)
    return unless parts

    hour = parts[:hour].to_i
    if parts.names.include?('half')
      hour = (hour % 12) + (parts[:half] == 'p' ? 12 : 0)
      hour = parts[:word] == 'noon' ? 12 : 0 if parts[:word]
    end
    month = parts[:month].match?(/\A\d+\z/) ? parts[:month].to_i : Date::ABBR_MONTHNAMES.index(parts[:month][0, 3])
    Time.new(parts[:year].to_i, month, parts[:day].to_i, hour, parts[:minute].to_i, 0, '+09:00') + 60
  rescue ArgumentError, TypeError
    nil
  end

  def get_json(path, version)
    JSON.parse(get(game_uri(path), headers: json_headers(version)))
  rescue JSON::ParserError
    raise SignedOut, "#{path} didn't return JSON"
  end

  def game_uri(path)
    now = (Time.now.to_f * 1000).to_i
    URI.join(GAME, "#{path}?_=#{now}&t=#{now}&uid=#{@uid}")
  end

  def json_headers(version)
    { 'X-Version' => version, 'X-Requested-With' => 'XMLHttpRequest',
      'Accept' => 'application/json, text/javascript, */*; q=0.01' }
  end

  def get(uri, headers: {}, html: false)
    request = Net::HTTP::Get.new(uri)
    request['Accept'] = 'text/html' if html
    game_request(request, headers)
  end

  def post(uri, body, headers: {})
    request = Net::HTTP::Post.new(uri)
    request['Content-Type'] = 'application/json'
    request['Origin'] = GAME.to_s.chomp('/')
    request.body = body
    game_request(request, headers)
  end

  def game_request(request, headers)
    uri = request.uri
    request['User-Agent'] = USER_AGENT
    request['Referer'] = GAME.to_s
    request['Cookie'] = @cookies.map { |name, value| "#{name}=#{value}" }.join('; ')
    headers.each { |name, value| request[name] = value }
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: true, open_timeout: 15, read_timeout: 30) do |http|
      http.request(request)
    end
    keep_cookies(response)
    raise SignedOut, "#{uri.path} redirected to #{response['Location']}" if response.is_a?(Net::HTTPRedirection)

    body = response.body.to_s.dup.force_encoding('UTF-8')
    raise RequestFailed.new("#{uri.path} returned #{response.code}", body) unless response.is_a?(Net::HTTPSuccess)

    body
  end

  # Keeps cookies the game sets, and drops ones it expires
  def keep_cookies(response)
    Array(response.get_fields('Set-Cookie')).each do |header|
      pair, *attributes = header.split(';').map(&:strip)
      name, value = pair.split('=', 2)
      next unless name && value

      expired = attributes.any? do |attribute|
        key, setting = attribute.split('=', 2)
        (key.casecmp?('max-age') && setting.to_i <= 0) || (key.casecmp?('expires') && past?(setting))
      end
      expired ? @cookies.delete(name) : @cookies[name] = value
    end
  end

  def past?(date)
    Time.httpdate(date.to_s) <= Time.now
  rescue ArgumentError
    false
  end

  def upload(payload)
    post_to_api(@api, payload)
  end

  # A unit the API refuses is reported, and doesn't stop the others
  def upload_unit(kind, data)
    post_to_api("#{@api.chomp('/')}/units", { 'kind' => kind, 'data' => data })
  rescue StandardError => e
    @problems << "#{kind} #{data['id']} wasn't added (#{e.message})"
    { 'status' => 'failed' }
  end

  def post_to_api(url, payload)
    request = Net::HTTP::Post.new(URI(url))
    request['Content-Type'] = 'application/json'
    request.body = JSON.generate(payload)
    api(request)
  end

  def api(request)
    request['Authorization'] = "Bearer #{@token}"
    uri = request.uri
    response = Net::HTTP.start(uri.host, uri.port, use_ssl: uri.scheme == 'https', open_timeout: 15,
                                                   read_timeout: 60) { |http| http.request(request) }
    raise "The API returned #{response.code}: #{response.body.to_s[0, 200]}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  end

  # A curator's re-fetch request (Database > Refresh) that this script hasn't
  # acted on yet, as its ISO 8601 time. Asks the API, not the game; any
  # failure counts as no request.
  def new_refetch_request(state)
    return if @api.nil? || @token.nil?

    requested = refetch_requested_at
    requested if requested && (!state['refetched'] || Time.iso8601(requested) > Time.iso8601(state['refetched']))
  rescue StandardError => e
    warn "Couldn't check for a re-fetch request: #{e.class}: #{e.message}"
    nil
  end

  def refetch_requested_at
    api(Net::HTTP::Get.new(URI("#{@api.chomp('/')}/refetch")))['requested_at']
  end

  def load_cookies
    raise SignedOut, "no cookie file at #{@cookie_file}" unless File.exist?(@cookie_file)

    JSON.parse(File.read(@cookie_file))
  end

  def save_cookies
    File.write(@cookie_file, JSON.generate(@cookies))
    File.chmod(0o600, @cookie_file)
  end

  def load_state
    File.exist?(@state_file) ? JSON.parse(File.read(@state_file)) : {}
  end

  # Keeps the last re-fetch request acted on across banners
  def save_state(state)
    state = state.merge('refetched' => state['refetched'] || load_state['refetched']).compact
    File.write(@state_file, JSON.generate(state))
  end

  def fail_with(message)
    warn message
    alert(message)
    exit 1
  end

  def alert(message)
    return unless @webhook

    uri = URI(@webhook)
    Net::HTTP.post(uri, JSON.generate(content: "Gacha rates: #{message}"), 'Content-Type' => 'application/json')
  rescue StandardError => e
    warn "Couldn't send the alert: #{e.class}"
  end
end

if $PROGRAM_NAME == __FILE__
  fetcher = GachaRatesFetcher.new(force: ARGV.include?('--force'), dry_run: ARGV.include?('--dry-run'))
  if ARGV.include?('--import-cookies') then fetcher.import_cookies($stdin.read)
  elsif (at = ARGV.index('--inspect')) then fetcher.inspect_units(ARGV[at + 1].to_s.split(','))
  else fetcher.run
  end
end
