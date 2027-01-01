require 'rails_helper'
require Rails.root.join('script/fetch_gacha_rates')

RSpec.describe GachaRatesFetcher do
  let(:dir) { Dir.mktmpdir }
  let(:env) do
    { 'GBF_UID' => '123', 'GBF_COOKIE_FILE' => File.join(dir, 'cookies.json'),
      'GACHA_RATES_URL' => 'https://api.example/v1/gacha/banners', 'GACHA_RATES_TOKEN' => 'secret' }
  end
  let(:fetcher) { described_class.new(env) }
  let(:payload) { gacha_banner_payload }
  let(:list) { { 'legend' => { 'lineup' => [payload['banner'].merge('id' => '211961', 'times' => '1'), payload['banner']] } } }
  let(:requests) { [] }
  let(:uploads) { [] }
  let(:refetch_requested_at) { nil }

  after { FileUtils.remove_entry(dir) }

  def respond(path)
    case path
    when '/' then '<script>Game = {"version": "1791424018"}</script>'
    when '/gacha/list' then JSON.generate(list)
    when %r{\A/gacha/provision_ratio/legend/211960/([12])\z} then JSON.generate(payload['tabs'][Regexp.last_match(1)])
    end
  end

  before do
    allow(fetcher).to receive(:get) do |uri, headers: {}, **|
      requests << [uri.to_s, headers]
      respond(uri.path) || raise("unexpected #{uri}")
    end
    allow(fetcher).to receive(:upload) do |body|
      uploads << body
      { 'game_id' => '211960', 'items' => 9, 'unmatched' => 0 }
    end
    allow(fetcher).to receive(:refetch_requested_at) { refetch_requested_at }
    allow(fetcher).to receive(:puts).and_call_original
    allow(fetcher).to receive(:puts).with(/\ASaved \d+ cookies/)
    fetcher.import_cookies("Cookie: wing=abc; t=1; access_gbtk=x; access_gbtk=y\n")
  end

  it 'imports a copied Cookie header, keeping the first of a repeated name' do
    expect(fetcher).to have_received(:puts).with("Saved 3 cookies to #{env['GBF_COOKIE_FILE']}")
    expect(JSON.parse(File.read(env['GBF_COOKIE_FILE']))).to eq('wing' => 'abc', 't' => '1', 'access_gbtk' => 'x')
    expect(File.stat(env['GBF_COOKIE_FILE']).mode & 0o777).to eq(0o600)
  end

  it "uploads the 10-part banner's lineup entry and both rate tabs, with the game's version" do
    expect { fetcher.run }.to output(/Uploaded banner 211960/).to_stdout
    uploaded = uploads.last
    expect(uploaded['banner']).to include('id' => '211960', 'service_start' => '2026/10/9 19:00')
    expect(uploaded['tabs'].keys).to eq(%w[1 2])
    expect(GachaSimulation::BannerImport.call(JSON.parse(JSON.generate(uploaded)))['items']).to eq(9)
    ratio = requests.find { |url, _| url.include?('provision_ratio') }
    expect(ratio[0]).to include('uid=123')
    expect(ratio[1]).to include('X-Version' => '1791424018')
  end

  context 'when the uploaded banner is running' do
    before { travel_to Time.zone.parse('2026-10-10 12:00 JST') }

    it "doesn't contact the game until the banner ends, unless forced" do
      expect { fetcher.run }.to output(/Uploaded/).to_stdout
      state = JSON.parse(File.read(File.join(dir, 'cookies-state.json')))
      expect(state).to eq('game_id' => '211960', 'ends_at' => '2026-10-12T19:00:00+09:00')

      requests.clear
      expect { fetcher.run }.to output(/runs until 2026-10-12T19:00:00\+09:00/).to_stdout
      expect(requests).to be_empty

      forced = described_class.new(env, force: true)
      allow(forced).to receive(:get) { |uri, **| respond(uri.path) }
      allow(forced).to receive(:upload).and_return({ 'game_id' => '211960', 'items' => 9, 'unmatched' => 0 })
      expect { forced.run }.to output(/Uploaded/).to_stdout
    end
  end

  context 'when a curator asks for a re-fetch while the banner is running' do
    let(:state_file) { File.join(dir, 'cookies-state.json') }

    before do
      travel_to Time.zone.parse('2026-10-10 12:00 JST')
      allow(fetcher).to receive(:puts)
      fetcher.run
      allow(fetcher).to receive(:puts).and_call_original
      requests.clear
      uploads.clear
    end

    it 'checks the game once and uploads the banner again' do
      allow(fetcher).to receive(:refetch_requested_at).and_return('2026-10-10T03:30:00.000Z')
      expect { fetcher.run }.to output(/re-fetch was requested.*Uploaded banner 211960/m).to_stdout
      expect(uploads.size).to eq(1)
      expect(JSON.parse(File.read(state_file)))
        .to eq('game_id' => '211960', 'ends_at' => '2026-10-12T19:00:00+09:00', 'refetched' => '2026-10-10T03:30:00.000Z')

      requests.clear
      expect { fetcher.run }.to output(/runs until/).to_stdout
      expect(requests).to be_empty
    end

    it "doesn't retry a request it already acted on when the game check fails" do
      allow(fetcher).to receive(:refetch_requested_at).and_return('2026-10-10T03:30:00.000Z')
      allow(fetcher).to receive(:game_version).and_raise(described_class::SignedOut, 'no game version')
      allow(fetcher).to receive(:alert)
      expect { fetcher.run }.to raise_error(SystemExit).and output(/signed out/).to_stderr

      allow(fetcher).to receive(:game_version).and_call_original
      requests.clear
      expect { fetcher.run }.to output(/runs until/).to_stdout
      expect(requests).to be_empty
    end

    it "doesn't use up a request on a dry run" do
      dry = described_class.new(env, dry_run: true)
      allow(dry).to receive_messages(refetch_requested_at: '2026-10-10T03:30:00.000Z', get: nil)
      allow(dry).to receive(:get) { |uri, **| respond(uri.path) }
      expect { dry.run }.to output(/re-fetch was requested/).to_stdout
      expect(JSON.parse(File.read(state_file))).not_to have_key('refetched')
    end

    it 'waits as usual when the API is unreachable' do
      allow(fetcher).to receive(:refetch_requested_at).and_raise(Errno::ECONNREFUSED)
      expect { fetcher.run }.to output(/runs until/).to_stdout.and output(/Couldn't check for a re-fetch/).to_stderr
      expect(requests).to be_empty
    end
  end

  it 'checks the game after the banner ends, and uploads the next one once listed' do
    travel_to Time.zone.parse('2026-10-10 12:00 JST')
    expect { fetcher.run }.to output(/Uploaded/).to_stdout

    travel_to Time.zone.parse('2026-10-12 19:05 JST')
    requests.clear
    expect { fetcher.run }.to output(/unchanged/).to_stdout
    expect(requests.map(&:first)).to all(satisfy { |url| url.exclude?('provision_ratio') })

    payload['banner'].merge!('id' => '211962', 'service_end' => '6:59 p.m., Oct 15, 2026 (JST)')
    allow(fetcher).to receive_messages(upload: { 'game_id' => '211962', 'items' => 9, 'unmatched' => 0 }, rates: payload['tabs']['1'])
    expect { fetcher.run }.to output(/Uploaded banner 211962/).to_stdout
    state = JSON.parse(File.read(File.join(dir, 'cookies-state.json')))
    expect(state).to eq('game_id' => '211962', 'ends_at' => '2026-10-15T19:00:00+09:00')
  end

  it 'records the end of a banner it already uploaded, so older state stops checking hourly' do
    travel_to Time.zone.parse('2026-10-10 12:00 JST')
    File.write(File.join(dir, 'cookies-state.json'), JSON.generate('game_id' => '211960', 'date' => '2026-10-10'))
    expect { fetcher.run }.to output(/unchanged/).to_stdout
    expect(JSON.parse(File.read(File.join(dir, 'cookies-state.json')))['ends_at']).to eq('2026-10-12T19:00:00+09:00')
  end

  context 'when the upload fails' do
    let(:state_file) { File.join(dir, 'cookies-state.json') }

    before do
      travel_to Time.zone.parse('2026-10-10 12:00 JST')
      allow(fetcher).to receive(:upload).and_raise(RuntimeError, 'The API returned 422')
      allow(fetcher).to receive(:alert)
    end

    it "alerts, and doesn't contact the game again until the banner ends" do
      expect { fetcher.run }.to raise_error(SystemExit).and output(/422.*--force/).to_stderr
      expect(fetcher).to have_received(:alert).with(/422/)
      expect(JSON.parse(File.read(state_file)))
        .to eq('game_id' => '211960', 'ends_at' => '2026-10-12T19:00:00+09:00', 'uploaded' => false)

      requests.clear
      expect { fetcher.run }.to output(/runs until/).to_stdout
      expect(requests).to be_empty
    end

    it 'tries the upload again once the banner ends, even if the game extended it' do
      expect { fetcher.run }.to raise_error(SystemExit).and output.to_stderr
      travel_to Time.zone.parse('2026-10-12 19:05 JST')
      payload['banner']['service_end'] = '6:59 p.m., Oct 15, 2026 (JST)'
      allow(fetcher).to receive(:upload).and_return({ 'game_id' => '211960', 'items' => 9, 'unmatched' => 0 })
      expect { fetcher.run }.to output(/Uploaded banner 211960/).to_stdout
      expect(JSON.parse(File.read(state_file))).to eq('game_id' => '211960', 'ends_at' => '2026-10-15T19:00:00+09:00')
    end
  end

  context 'when the banner has units the catalogue lacks' do
    let(:pages) { { '1040030200' => journal_weapon(id: '1040030200'), '3040692000' => journal_character } }
    let(:opened) { [] }
    let(:units) { [] }
    let(:missing) { { 'weapons' => ['1040030200'], 'summons' => [], 'characters' => [{ 'next_id' => '3040691000', 'count' => 1 }] } }
    let(:unit_status) { 'created' }

    before do
      travel_to Time.zone.parse('2026-10-10 12:00 JST')
      allow(fetcher).to receive(:sleep)
      allow(fetcher).to receive(:alert)
      allow(fetcher).to receive(:upload) { { 'game_id' => '211960', 'items' => 9, 'unmatched' => 1, 'missing' => missing } }
      allow(fetcher).to receive(:post) do |uri, body, headers: {}|
        request = JSON.parse(body)
        opened << [uri.path, request.values_at('weapon_id', 'summon_id', 'character_id').compact.first, headers['X-Version']]
        JSON.generate(pages[opened.last[1]] || { 'error' => 'none' })
      end
      allow(fetcher).to receive(:post_to_api) do |url, body|
        units << [url, body['kind'], body['data']['id']]
        { 'id' => body['data']['id'], 'name' => body['data']['name'], 'status' => unit_status }
      end
    end

    it 'opens their Journal pages slowly and sends them, walking past an unused character id' do
      expect { fetcher.run }.to output(/added Ragnarok \(1040030200\), Miamint \(3040692000\)/).to_stdout
      expect(opened).to eq([['/archive/weapon_detail', '1040030200', '1791424018'], ['/archive/npc_detail', '3040691000', '1791424018'],
                            ['/archive/npc_detail', '3040692000', '1791424018']])
      expect(units).to eq([['https://api.example/v1/gacha/banners/units', 'weapon', '1040030200'],
                           ['https://api.example/v1/gacha/banners/units', 'character', '3040692000']])
      expect(fetcher).to have_received(:sleep).with(2.5).exactly(3).times
      expect(fetcher).to have_received(:alert).once
    end

    it 'gives up on a character after two unused ids, and says so' do
      pages.delete('3040692000')
      expect { fetcher.run }.to output(/1 weapons have no character yet/).to_stdout
      expect(opened.size).to eq(3)
    end

    context 'when no character found is for the banner' do
      let(:unit_status) { 'ignored' }

      it 'stops at the page limit' do
        allow(fetcher).to receive(:parse_unit) { |_, id| { 'id' => id } }
        expect { fetcher.run }.to output(/no character yet/).to_stdout
        expect(opened.size).to eq(described_class::MAX_JOURNAL_PAGES)
      end
    end

    it 'keeps the banner uploaded, without retrying hourly, when the Journal signs the account out' do
      allow(fetcher).to receive(:post).and_return('{"auth_status":"require_auth"}')
      expect { fetcher.run }.to output(/stopped early.*SignedOut/).to_stdout
      expect(JSON.parse(File.read(File.join(dir, 'cookies-state.json')))).not_to have_key('uploaded')
      requests.clear
      expect { fetcher.run }.to output(/runs until/).to_stdout
      expect(requests).to be_empty
    end

    it 'carries on when the API refuses a unit' do
      allow(fetcher).to receive(:post_to_api).and_raise(RuntimeError, 'The API returned 422')
      expect { fetcher.run }.to output(/weapon 1040030200 wasn't added \(The API returned 422\)/).to_stdout
      expect(opened.size).to be > 1
    end

    it 'inspects ids without sending anything to the API' do
      expect { fetcher.inspect_units(%w[3040692000 3040999000]) }
        .to output(/a rate-up: .*"reward_id":1040000001.*3040692000: .*Miamint.*3040999000: not found\. ok: {"error":"none"}/m).to_stdout
      expect(units).to be_empty
      expect(fetcher).not_to have_received(:upload)
      expect(File.exist?(File.join(dir, 'cookies-state.json'))).to be(false)
    end
  end

  it "waits a day when it can't read the banner's end" do
    travel_to Time.zone.parse('2026-10-10 12:00 JST')
    allow(fetcher).to receive(:alert)
    payload['banner']['service_end'] = 'sometime soon'
    expect { fetcher.run }.to output(/Uploaded/).to_stdout.and output(/Couldn't read/).to_stderr
    expect(fetcher).to have_received(:alert).with(/checking again in a day/)
    ends_at = Time.iso8601(JSON.parse(File.read(File.join(dir, 'cookies-state.json')))['ends_at'])
    expect(ends_at).to eq(1.day.from_now)
  end

  it 'reads banner ends at noon and midnight' do
    { '12 noon, Nov 4, 2026 (JST)' => '2026-11-04T12:01:00+09:00', '2026/11/4 12:00' => '2026-11-04T12:01:00+09:00',
      '12 midnight, Nov 4, 2026 (JST)' => '2026-11-04T00:01:00+09:00' }.each do |text, expected|
      expect(fetcher.send(:banner_end, 'service_end' => text).iso8601).to eq(expected)
    end
  end

  it 'fails, and alerts, when the account is signed out' do
    allow(fetcher).to receive(:get).and_return('<html>login</html>')
    allow(fetcher).to receive(:alert)
    expect { fetcher.run }.to raise_error(SystemExit).and output(/signed out/).to_stderr
    expect(fetcher).to have_received(:alert).with(/signed out/)
  end

  it 'keeps cookies the game sets and drops the ones it expires' do
    fetcher.instance_variable_set(:@cookies, { 'wing' => 'abc', 't' => '1' })
    response = Net::HTTPOK.new('1.1', '200', 'OK')
    response.add_field('Set-Cookie', 'wing=new; path=/; HttpOnly')
    response.add_field('Set-Cookie', 't=; expires=Thu, 01 Jan 1970 00:00:00 GMT')
    response.add_field('Set-Cookie', 'midship=m; Max-Age=2592000')
    fetcher.send(:keep_cookies, response)
    expect(fetcher.instance_variable_get(:@cookies)).to eq('wing' => 'new', 'midship' => 'm')
  end
end
