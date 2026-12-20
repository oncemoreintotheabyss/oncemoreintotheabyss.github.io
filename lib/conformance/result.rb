# frozen_string_literal: true

require 'json'
require_relative 'count'

module Conformance
  class InvalidResult < StandardError; end

  # One results file written by a package's conformance tests: how many tests
  # of one upstream suite file or directory pass. Packages write them with
  # ConformanceRunner; older results were written by a template each package
  # copied. `upstream_total` is how many tests the suite has for the spec, run
  # or not; nil when the result does not say. ConformanceRunner adds `errors`
  # (run, not passing: crashed or checked nothing), `skipped` (not run, each
  # for a reason in `skip_reasons`), and `errata` (tests checked
  # against a corrected expectation because upstream's is wrong); a result
  # without them has none. It may also name the `spec` it measures, by its
  # browser-specs shortname, and count again, in `standings`, the tests whose
  # standing differs from the spec's (`proposal`, `tentative`): each standing's
  # `passing`, `total`, and `upstream_total`, already in the result's counts.
  Result = Data.define(:area, :errata, :errors, :expected_failures, :name, :package, :passing, :path, :revision,
                       :skip_reasons, :skipped, :spec, :standings, :suite, :total, :upstream_total) do
    include Percent

    def self.read(file)
      fields = JSON.parse(File.read(file))
      parse(fields, source: file)
    end

    # A result from fields already parsed, checked as a results file is;
    # `source` names where they came from in an error.
    def self.parse(fields, source:) = new(**ResultFields.new(fields:, file: source).to_h)

    # The fields as a results file has them, keys sorted; the ones
    # ConformanceRunner adds only when they are not zero.
    def to_data
      data = ResultFields::COUNTS.merge(ResultFields::TEXTS).transform_values { public_send(it) }
      data['upstreamTotal'] = upstream_total if upstream_total
      data['spec'] = spec if spec
      data.merge(standings_data).merge(runner_data).sort.to_h
    end

    private

    def standings_data
      return {} if standings.empty?

      { 'standings' => standings.transform_values { |counts| ResultFields::STANDING_COUNTS.transform_values { counts[it] } } }
    end

    def runner_data
      counts = ResultFields::RUNNER_COUNTS.to_h { |key, name| [key, public_send(name)] }.select { _2.positive? }
      skip_reasons.any? ? counts.merge('skipReasons' => skip_reasons) : counts
    end
  end

  # Checks the JSON of one results file and turns it into Result's fields.
  class ResultFields
    COUNTS = { 'expectedFailures' => :expected_failures, 'passing' => :passing, 'total' => :total }.freeze
    RUNNER_COUNTS = { 'errata' => :errata, 'errors' => :errors, 'skipped' => :skipped }.freeze
    STANDING_COUNTS = { 'passing' => :passing, 'total' => :total, 'upstreamTotal' => :upstream_total }.freeze
    TEXTS = { 'area' => :area, 'name' => :name, 'package' => :package, 'path' => :path, 'revision' => :revision,
              'suite' => :suite }.freeze

    def initialize(fields:, file:)
      @fields = fields
      @file = file
    end

    def to_h
      result = texts.merge(counts).merge(runner_counts)
      check_counts(result)
      result.merge(skip_reasons: skip_reasons(result.fetch(:skipped)), spec:, standings: standings(result),
                   upstream_total:)
    end

    private

    def check_counts(result)
      total, passing = result.values_at(:total, :passing)
      if total.zero? && !upstream_total&.positive?
        invalid('total is zero: was the suite fetched? A file not run yet gives its upstreamTotal.')
      end
      invalid('passing is more than total') if passing > total
      invalid('errors are more than the tests that did not pass') if result.fetch(:errors) > total - passing
    end

    def upstream_total
      return nil unless @fields.key?('upstreamTotal')

      value = @fields.fetch('upstreamTotal')
      invalid('upstreamTotal must be a non-negative integer') unless count?(value)
      invalid('upstreamTotal is less than total') if value < field('total')

      value
    end

    def spec
      value = @fields['spec']
      invalid('spec must be a non-empty string') unless value.nil? || (value.is_a?(String) && !value.empty?)

      value
    end

    # Each standing's counts, which cannot be more than the result's own.
    def standings(result)
      standings = @fields.fetch('standings', {})
      invalid('standings must map standings to counts') unless standings.is_a?(Hash)
      whole = { passing: result.fetch(:passing), total: result.fetch(:total), upstream_total: upstream_total }
      standings.to_h do |standing, counts|
        parsed = standing_counts(standing, counts)
        over = parsed.any? { |name, count| whole[name] && count > whole[name] }
        invalid("standings #{standing} count more than the result") if over
        [standing, parsed]
      end
    end

    def standing_counts(standing, counts)
      invalid("standings #{standing} must give #{STANDING_COUNTS.keys.join(', ')}") unless counts.is_a?(Hash)
      STANDING_COUNTS.to_h { |key, name| [name, count("standings #{standing} #{key}", counts[key])] }
    end

    def skip_reasons(skipped)
      reasons = @fields.fetch('skipReasons', {})
      unless reasons.is_a?(Hash) && reasons.all? { |reason, count| reason.is_a?(String) && count?(count) }
        invalid('skipReasons must map reasons to non-negative integers')
      end
      invalid('skipReasons do not add up to skipped') unless reasons.values.sum == skipped

      reasons
    end

    def texts
      TEXTS.to_h do |key, name|
        value = field(key)
        invalid("#{key} must be a non-empty string") unless value.is_a?(String) && !value.empty?

        [name, value]
      end
    end

    def counts
      COUNTS.to_h { |key, name| [name, count(key, field(key))] }
    end

    def runner_counts
      RUNNER_COUNTS.to_h { |key, name| [name, count(key, @fields.fetch(key, 0))] }
    end

    def count(key, value)
      invalid("#{key} must be a non-negative integer") unless count?(value)

      value
    end

    def count?(value) = value.is_a?(Integer) && !value.negative?

    def field(key)
      invalid("#{key} is missing") unless @fields.key?(key)

      @fields.fetch(key)
    end

    def invalid(message)
      raise InvalidResult, "#{@file}: #{message}"
    end
  end
end
