# frozen_string_literal: true

require 'json'

module Conformance
  # How mature each web spec is upstream, from w3c/browser-specs' index.json,
  # which script/fetch-browser fetches at a pinned commit. A result names its
  # spec by its shortname.
  class SpecIndex
    # One spec of the index: who publishes it, its latest status, and its
    # standing (good, pending, or discontinued).
    Entry = Data.define(:organization, :status, :standing, :url) do
      # "W3C Working Draft", with the standing after it unless it is good.
      def badge
        badge = [organization, status].compact.join(' ')
        standing == 'good' ? badge : "#{badge} (#{standing})"
      end
    end

    def self.read(file) = new(JSON.parse(File.read(file)))

    def initialize(entries)
      @entries = entries.to_h { [it.fetch('shortname'), it] }
    end

    # The spec with this shortname, or nil when the index does not know it.
    def [](shortname)
      entry = @entries[shortname]
      return nil unless entry

      status = entry.dig('release', 'status') || entry.dig('nightly', 'status')
      Entry.new(organization: entry['organization'], status:, standing: entry['standing'], url: entry['url'])
    end
  end
end
