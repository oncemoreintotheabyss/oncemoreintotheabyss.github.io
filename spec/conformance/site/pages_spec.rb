# frozen_string_literal: true

require 'tmpdir'
require_relative '../../../lib/conformance/site/catalog'
require_relative '../../../lib/conformance/site/pages'
require_relative '../../../lib/conformance/site/suite_sources'
require_relative '../../../lib/conformance/spec_index'
require_relative '../../../lib/conformance/web_features'

RSpec.describe Conformance::Site::Pages do
  let(:folder) { Dir.mktmpdir }
  let(:site) { File.join(folder, 'spec') }

  before do
    fixtures = File.expand_path('../../fixtures/conformance-site', __dir__)
    repo = File.join(fixtures, 'repo')
    catalog = Conformance::Site::Catalog.load(results_folders: [File.join(fixtures, 'results')], root: repo)
    commit = { url: 'https://github.com/example/browser/commit/0123abcdef', label: '0123abc' }
    sources = Conformance::Site::SuiteSources.new(root: repo)
    spec_index = Conformance::SpecIndex.read(File.expand_path('../../fixtures/browser-specs/index.json', __dir__))
    web_features = Conformance::WebFeatures.read(File.expand_path('../../fixtures/web-features/data.json', __dir__))
    standing = Conformance::Site::Standing.new(spec_index:, web_features:)
    described_class.new(catalog:, commit:, sources:, standing:, updated: '2026-12-10').write(folder)
  end

  after { FileUtils.remove_entry(folder) }

  def page(path) = File.read(File.join(site, path, 'index.html'))

  it 'writes a home page, a page per area, and a page per spec' do
    pages = Dir.glob('**/index.html', base: site)

    expect(pages).to include('index.html', 'networking/index.html', 'networking/wpt-fetch/index.html')
  end

  it 'writes its stylesheet' do
    expect(File).to exist(File.join(site, 'style.css'))
  end

  it 'gives each area a row linking to its page, with its passing and upstream counts' do
    expect(page('.')).to include('<a href="networking/">Networking</a>', '>7<', '>17<')
  end

  it 'puts the share passing before each bar, as a whole percent rounded down' do
    expect(page('.')).to include('<span class="percent">41%</span>', '<span class="percent">96%</span>')
  end

  it 'gives each area the share of its standards’ own tests passing, without tentative tests and proposals' do
    expect(page('.')).to include('<td class="number">37%</td>')
  end

  it 'gives each spec the share of the standard’s own tests passing' do
    expect(page('networking')).to include('<td class="number">60%</td>')
  end

  it 'says on a spec’s page how much of the standard alone passes, when tests were left out for it' do
    summary = '60% of the standard alone, leaving out 1 tentative test or proposal'

    expect(page('networking/wpt-fetch')).to include(summary)
  end

  it 'says nothing of the standard alone on a spec page that leaves nothing out' do
    expect(page('networking/wpt-referrer-policy')).not_to include('standard alone')
  end

  it 'marks a finished spec with a check before its name' do
    expect(page('html')).to include('<td>✅ <a href="html5lib-tree/">html5lib tree</a>')
  end

  it 'marks a finished area with a check before its name on the home page' do
    expect(page('.')).to include('<td>✅ <a href="html/">HTML</a>', '<td><a href="networking/">Networking</a>')
  end

  it 'lists an area’s specs by the share of upstream passing, the most first' do
    css = page('css')

    expect(css.index('css small')).to be < css.index('css big')
  end

  it 'badges each spec on its area page with its status upstream, linked to the spec' do
    badge = '<a class="badge good" href="https://fetch.spec.whatwg.org/">WHATWG Living Standard</a>'

    expect(page('networking')).to include(badge)
  end

  it 'says so in the badge of a spec not in good standing' do
    expect(page('css')).to include('W3C Unofficial Proposal Draft (pending)</a>')
  end

  it 'gives each row of an area its standing, or none when browser-specs has no spec for it' do
    expect(page('css')).to include('<tr data-standing="pending">', '<tr data-standing="none">')
  end

  it 'filters an area’s specs by the standings it has' do
    css = page('css')

    expect([css.include?('value="pending"'), css.include?('value="none"'), css.include?('value="discontinued"')])
      .to eq([true, true, false])
  end

  it 'gives each spec’s Baseline status beside its badge, from the web features it covers' do
    baseline = '<small class="baseline">Baseline: 1 widely available, 1 newly available, 1 limited · 1 discouraged'

    expect(page('networking')).to include(baseline)
  end

  it 'gives no Baseline status for a spec that covers no web feature' do
    expect(page('css')).not_to include('class="baseline"')
  end

  it 'gives a spec’s Baseline status on its own page' do
    expect(page('networking/wpt-referrer-policy')).to include('Baseline: 1 widely available')
  end

  it 'badges a spec on its own page' do
    expect(page('networking/wpt-referrer-policy')).to include('W3C Candidate Recommendation Snapshot</a>')
  end

  it 'links each file to its upstream source' do
    revision = '81d7e265a21b36ca4e752e6359d2024d8fffba78'
    link = "https://github.com/web-platform-tests/wpt/blob/#{revision}/fetch/api/one.any.js"

    expect(page('networking/wpt-fetch')).to include("href=\"#{link}\"")
  end

  it 'lists each file’s support decisions, linking where each was decided' do
    link = '<a href="https://github.com/example/browser/issues/1141">https://github.com/example/browser/issues/1141</a>'

    expect(page('networking/wpt-fetch')).to include(
      'Supported ahead of the standard: fetches a FLAC file', link, 'Not supported: fetches over a retired protocol'
    )
  end

  it 'lists each file’s failing tests by name' do
    expect(page('networking/wpt-fetch')).to include('<li>redirect follows a 301</li>')
  end

  it 'shows a folder that only has listed failures as 0% and all failing' do
    bar = '<span class="percent">0%</span><div class="bar"><span class="failing"'

    expect(page('javascript/test262-built-ins')).to include(bar)
  end

  it 'says which commit the results are from, with a link to it' do
    link = '<a href="https://github.com/example/browser/commit/0123abcdef">2026-12-10, commit 0123abc</a>'

    expect(page('.')).to include(link)
  end
end
