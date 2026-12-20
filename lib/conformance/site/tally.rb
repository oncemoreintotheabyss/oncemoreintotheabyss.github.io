# frozen_string_literal: true

module Conformance
  module Site
    # Upstream tests counted by what happened to them: passing, failing (the
    # expected failures), and not run yet. `known` is false when some result
    # did not say how many tests its suite has, so `not_run` is a lower bound.
    # `beyond` counts again the tests whose standing differs from their spec's
    # (tentative tests and proposals), which `standard` leaves out.
    Tally = Data.define(:passing, :failing, :not_run, :known, :beyond) do
      def self.zero = new(passing: 0, failing: 0, not_run: 0, known: true)

      def self.of(result)
        upstream = result.upstream_total
        new(passing: result.passing, failing: result.total - result.passing,
            not_run: upstream ? upstream - result.total : 0, known: !upstream.nil?,
            beyond: Beyond.of(result.standings.values))
      end

      def initialize(passing:, failing:, not_run:, known:, beyond: Beyond::ZERO) = super

      def +(other)
        Tally.new(passing: passing + other.passing, failing: failing + other.failing,
                  not_run: not_run + other.not_run, known: known && other.known, beyond: beyond + other.beyond)
      end

      # The tests of the standards alone: the tentative tests and proposals left out.
      def standard
        Tally.new(passing: passing - beyond.passing, failing: failing - beyond.failing,
                  not_run: not_run - beyond.not_run, known:)
      end

      def beyond_standard? = beyond != Beyond::ZERO

      def upstream = passing + failing + not_run

      # The share of upstream tests passing, exact, for ordering.
      def share = upstream.zero? ? 0 : Rational(passing, upstream)

      def complete? = known && failing.zero? && not_run.zero? && passing.positive?
    end

    # The tests a tally counts again because their standing differs from
    # their spec's, from each result's `standings`.
    Beyond = Data.define(:passing, :failing, :not_run) do
      def self.of(standings)
        standings.map do |counts|
          new(passing: counts[:passing], failing: counts[:total] - counts[:passing],
              not_run: counts[:upstream_total] - counts[:total])
        end.reduce(self::ZERO, :+)
      end

      def +(other)
        with(passing: passing + other.passing, failing: failing + other.failing, not_run: not_run + other.not_run)
      end
    end
    Beyond::ZERO = Beyond.new(passing: 0, failing: 0, not_run: 0)
  end
end
