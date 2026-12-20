# frozen_string_literal: true

require_relative '../../../lib/conformance/site/catalog'

RSpec.describe Conformance::Site::Catalog do
  let(:fixtures) { File.expand_path('../../fixtures/conformance-site', __dir__) }
  let(:catalog) do
    described_class.load(results_folders: [File.join(fixtures, 'results')], root: File.join(fixtures, 'repo'))
  end

  def spec(name) = catalog.specs.fetch(name)

  it 'groups the specs by area, areas sorted' do
    areas = catalog.areas.transform_values { it.map(&:name).sort }

    expect(areas).to eq(
      'CSS'        => ['css big', 'css small'],
      'HTML'       => ['html5lib tree'],
      'JavaScript' => ['test262 built-ins', 'webidl2.js syntax'],
      'Networking' => ['wpt fetch', 'wpt referrer-policy']
    )
  end

  it 'builds each spec a tree of its upstream folders and files' do
    expect(spec('wpt fetch').root.descend('fetch/api').children.keys.sort).to eq(%w[one.any.js two.any.js])
  end

  it 'adds up a spec’s results' do
    expect(spec('wpt fetch').tally).to have_attributes(passing: 7, failing: 2, not_run: 2)
  end

  it 'adds up two packages that run the same file, as the report does' do
    expect(spec('html5lib tree').tally.passing).to eq(8)
  end

  it 'names the packages that run a spec' do
    expect(spec('html5lib tree').packages).to eq(%w[Alpha Gamma])
  end

  it 'names the browser-specs shortnames its results give, none when they give none' do
    expect([spec('wpt fetch').shortnames, spec('html5lib tree').shortnames]).to eq([['fetch'], []])
  end

  it 'places each package’s expected-failure lists on its specs' do
    expect(spec('wpt fetch').root.descend('fetch/api/one.any.js').failing_names)
      .to eq(['redirect follows a 301', 'redirect follows a 302'])
  end

  it 'places each package’s support decisions on the file they are for' do
    decisions = spec('wpt fetch').root.descend('fetch/api/one.any.js').decisions

    expect(decisions.map { [it.id, it.supported] })
      .to eq([['fetches a FLAC file', true], ['fetches over a retired protocol', false]])
  end

  it 'leaves out the lists that name no result' do
    expect(catalog.unplaced).to eq(['Beta/round-trip/tests1.dat'])
  end
end
