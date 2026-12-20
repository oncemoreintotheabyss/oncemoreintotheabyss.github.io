# frozen_string_literal: true

require_relative '../web_features'

module Conformance
  module Site
    # How mature each row's specs are upstream: their browser-specs entries
    # and standing, and the Baseline status of the web features they cover.
    class Standing
      # The standings an area can be filtered by, in order, with their labels;
      # `none` is a spec browser-specs does not list, or a row that names none.
      LABELS = {
        'good'         => 'Good standing',
        'pending'      => 'Pending',
        'discontinued' => 'Discontinued',
        'none'         => 'Not in browser-specs'
      }.freeze

      # `spec_index` is browser-specs' index; `web_features` is web-features' data.
      def initialize(spec_index:, web_features:)
        @spec_index = spec_index
        @web_features = web_features
      end

      # The browser-specs entries of the specs a row names, leaving out the
      # ones the index does not know.
      def entries(spec) = spec.shortnames.filter_map { @spec_index[it] }

      # A row's standings, `none` when it has none.
      def standings(spec)
        found = entries(spec).map(&:standing).uniq
        found.empty? ? ['none'] : LABELS.keys & found
      end

      # The standings of an area's rows, in filter order, with their labels.
      def filters(specs) = LABELS.slice(*specs.flat_map { standings(it) })

      # The Baseline status of the web features a row's specs cover.
      def baseline(spec)
        entries(spec).map { @web_features.baseline(it.urls) }.reduce(WebFeatures::Baseline.zero, :+)
      end
    end
  end
end
