# frozen_string_literal: true

require_relative '../../lib/conformance/spec_index'

RSpec.describe Conformance::SpecIndex do
  let(:index) { described_class.read(File.expand_path('../fixtures/browser-specs/index.json', __dir__)) }

  it 'gives a spec’s standing, and nil for a spec it does not know' do
    expect([index['fetch'].standing, index['css-conditional-values-1'].standing, index['unknown']])
      .to eq(['good', 'pending', nil])
  end

  it 'badges a spec with its publisher and its released status before its nightly one' do
    expect([index['referrer-policy'].badge, index['fetch'].badge])
      .to eq(['W3C Candidate Recommendation Snapshot', 'WHATWG Living Standard'])
  end

  it 'adds the standing to the badge of a spec not in good standing' do
    expect([index['css-conditional-values-1'].badge, index['partitioned-cookies'].badge])
      .to eq(['W3C Unofficial Proposal Draft (pending)', 'IETF (discontinued)'])
  end

  it 'links to the spec' do
    expect(index['fetch'].url).to eq('https://fetch.spec.whatwg.org/')
  end

  it 'gives every address the spec is published at, released and nightly' do
    expect(index['referrer-policy'].urls)
      .to eq(['https://www.w3.org/TR/referrer-policy/', 'https://w3c.github.io/webappsec-referrer-policy/'])
  end
end
