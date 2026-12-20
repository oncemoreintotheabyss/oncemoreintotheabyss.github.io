# frozen_string_literal: true

require 'json'

module Conformance
  module Site
    # What a package chose for one upstream test: `supported` ahead of the
    # standard, or not supported, and where it was decided.
    Decision = Data.define(:id, :supported, :decision)

    # A package's support decisions (`Tests/SupportDecisions/<suite>/<path>.json`,
    # as ConformanceRunner reads them), placed on the node of the file each list
    # is for: its path is a result's, so no list needs guessing.
    class SupportDecisions
      def initialize(folder:)
        @folder = folder
      end

      # Places on each node with a result of `package` the decisions listed for it.
      def place(specs, package:)
        specs.each do |spec|
          spec.root.reported_paths.each do |path|
            node = spec.root.descend(path)
            next unless node.results.any? { it.package == package }

            node.decisions.concat(read(File.join(@folder, spec.suite, "#{path}.json")))
          end
        end
      end

      private

      def read(file)
        return [] unless File.exist?(file)

        JSON.parse(File.read(file)).map do |entry|
          Decision.new(id: entry.fetch('id'), supported: entry.fetch('supported'), decision: entry.fetch('decision'))
        end
      end
    end
  end
end
