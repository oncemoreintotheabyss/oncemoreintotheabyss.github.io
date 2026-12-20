# frozen_string_literal: true

require_relative 'node'

module Conformance
  # The conformance site: script/build.
  module Site
    # One row of the report: an upstream suite's tests for one standard, such
    # as "wpt fetch", with its tree of folders and files.
    class Spec
      attr_reader :area, :name, :packages, :root, :revision, :shortnames, :suite

      # `shortnames` are the browser-specs shortnames its results name, so a
      # row that names none has none.
      def initialize(name:, area:, suite:, revision:)
        @name = name
        @area = area
        @suite = suite
        @revision = revision
        @packages = []
        @shortnames = []
        @root = Node.new(name: suite, path: '')
      end

      def add(result)
        @packages |= [result.package]
        @shortnames = (@shortnames | [result.spec]).sort if result.spec
        @root.descend(result.path).results << result
      end

      def tally = root.tally

      def slug = Site.slug(name)
    end

    def self.words(text) = text.downcase.split(/[^a-z0-9]+/).reject(&:empty?)

    def self.slug(text) = text.downcase.gsub(/[^a-z0-9]+/, '-').gsub(/\A-|-\z/, '')
  end
end
