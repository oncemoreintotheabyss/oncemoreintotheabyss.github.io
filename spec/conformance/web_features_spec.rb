# frozen_string_literal: true

require_relative '../../lib/conformance/web_features'

RSpec.describe Conformance::WebFeatures do
  let(:features) { described_class.read(File.expand_path('../fixtures/web-features/data.json', __dir__)) }

  it 'counts the Baseline status of the features a spec’s addresses cover' do
    expect(features.baseline(['https://fetch.spec.whatwg.org/']))
      .to have_attributes(widely: 1, newly: 1, limited: 1, discouraged: 1)
  end

  it 'covers a feature through any of the spec’s addresses' do
    urls = ['https://www.w3.org/TR/referrer-policy/', 'https://w3c.github.io/webappsec-referrer-policy/']

    expect(features.baseline(urls).widely).to eq(1)
  end

  it 'covers no feature for a spec it has none of' do
    expect(features.baseline(['https://example.com/spec/'])).to be_empty
  end

  it 'says it in words, leaving out what it has none of' do
    expect(features.baseline(['https://fetch.spec.whatwg.org/']).to_s)
      .to eq('Baseline: 1 widely available, 1 newly available, 1 limited · 1 discouraged')
  end

  it 'adds two tallies up' do
    urls = ['https://fetch.spec.whatwg.org/', 'https://w3c.github.io/webappsec-referrer-policy/']
    tallies = urls.map { features.baseline([it]) }

    expect(tallies.reduce(:+).widely).to eq(2)
  end
end
