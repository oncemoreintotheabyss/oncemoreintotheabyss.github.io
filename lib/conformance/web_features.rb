# frozen_string_literal: true

require 'json'

module Conformance
  # The web's features and their Baseline status, from the web-features
  # package's data.json, which script/fetch-browser fetches as the published
  # npm tarball at a pinned version, with curl and tar. A spec covers the
  # features whose spec links point into it.
  class WebFeatures
    # How many of a spec's features are widely available, newly available,
    # or limited, and how many are discouraged.
    Baseline = Data.define(:widely, :newly, :limited, :discouraged) do
      def self.zero = new(widely: 0, newly: 0, limited: 0, discouraged: 0)

      def +(other) = with(**to_h { |key, count| [key, count + other.public_send(key)] })

      def empty? = to_h.values.all?(&:zero?)

      def to_s
        available = { 'widely available' => widely, 'newly available' => newly, 'limited' => limited }
                    .reject { |_, count| count.zero? }.map { |label, count| "#{count} #{label}" }
        words = "Baseline: #{available.join(', ')}"
        discouraged.zero? ? words : "#{words} · #{discouraged} discouraged"
      end
    end

    def self.read(file) = new(JSON.parse(File.read(file)).fetch('features'))

    def initialize(features)
      @features = features.values.select { it['kind'] == 'feature' }
    end

    # The Baseline status of the features any of these addresses covers.
    def baseline(urls)
      @features.select { covered?(it, urls) }.map { tally(it) }.reduce(Baseline.zero, :+)
    end

    private

    def covered?(feature, urls)
      Array(feature['spec']).any? do |link|
        address = link.split('#').first
        urls.any? { address.start_with?(it) }
      end
    end

    def tally(feature)
      status = feature.dig('status', 'baseline')
      Baseline.new(widely: status == 'high' ? 1 : 0, newly: status == 'low' ? 1 : 0,
                   limited: status == false ? 1 : 0, discouraged: feature['discouraged'] ? 1 : 0)
    end
  end
end
