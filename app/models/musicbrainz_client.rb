require "net/http"
require "json"
require "cgi"

class MusicbrainzClient
  BASE_URL = "https://musicbrainz.org/ws/2"
  USER_AGENT = "MTV/1.0 (https://github.com/jmckible/mtv)"

  class Error < StandardError; end

  def find_recording(artist:, title:)
    query = build_query(artist: artist, title: title)
    response = get("/recording", query: query, fmt: "json", limit: 10)

    recordings = response["recordings"]
    return {} unless recordings&.any?

    # Look through top recordings for best album match
    album = find_best_album(recordings)

    {
      album: album,
      musicbrainz_recording_id: recordings.first["id"]
    }
  end

  private

  def build_query(artist:, title:)
    parts = []
    parts << %(artist:"#{escape_lucene(artist)}") if artist.present?
    parts << %(recording:"#{escape_lucene(title)}") if title.present?
    parts.join(" AND ")
  end

  def escape_lucene(str)
    # Escape special Lucene characters
    str.to_s.gsub(/([+\-&|!(){}\[\]^"~*?:\\])/, '\\\\\1')
  end

  def find_best_album(recordings)
    # Collect all releases from top-scoring recordings
    all_releases = recordings.flat_map { |r| r["releases"] || [] }
    return nil if all_releases.empty?

    # Score and sort releases
    scored = all_releases.map { |r| [release_score(r), r] }
    best = scored.max_by(&:first)

    best&.last&.dig("title")
  end

  def release_score(release)
    rg = release["release-group"] || {}
    primary = rg["primary-type"]
    secondary = rg["secondary-types"] || []

    score = 0

    # Prefer albums > EPs > singles
    case primary
    when "Album" then score += 100
    when "EP" then score += 50
    when "Single" then score += 25
    end

    # Penalize non-studio releases heavily
    score -= 200 if secondary.include?("Live")
    score -= 150 if secondary.include?("Compilation")
    score -= 150 if secondary.include?("Soundtrack")
    score -= 100 if secondary.include?("Remix")
    score -= 100 if secondary.include?("DJ-mix")
    score -= 50 if secondary.include?("Demo")

    # Penalize titles that look like bootleg dates
    score -= 200 if release["title"]&.match?(/\A\d{4}-\d{2}-\d{2}:/)

    score
  end

  def get(path, params = {})
    uri = URI("#{BASE_URL}#{path}")
    uri.query = URI.encode_www_form(params)

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.cert_store = OpenSSL::X509::Store.new.tap(&:set_default_paths)
    http.open_timeout = 10
    http.read_timeout = 10

    request = Net::HTTP::Get.new(uri)
    request["User-Agent"] = USER_AGENT
    request["Accept"] = "application/json"

    response = http.request(request)

    case response
    when Net::HTTPSuccess
      JSON.parse(response.body)
    when Net::HTTPTooManyRequests
      raise Error, "Rate limited by MusicBrainz"
    else
      raise Error, "MusicBrainz API error: #{response.code}"
    end
  end
end
