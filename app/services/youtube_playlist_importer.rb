require "net/http"
require "json"

class YoutubePlaylistImporter
  BASE_URL = "https://www.googleapis.com/youtube/v3"

  def initialize(playlist_url_or_id, api_key: Rails.application.credentials.youtube_api_key)
    @playlist_id = extract_playlist_id(playlist_url_or_id)
    @api_key = api_key
  end

  def import
    playlist_data = fetch_playlist_details
    videos_data = fetch_all_playlist_items
    video_details = fetch_video_details(videos_data.map { |v| v[:youtube_video_id] })

    playlist = Playlist.find_or_initialize_by(youtube_playlist_id: @playlist_id)
    playlist.title = playlist_data[:title]
    playlist.thumbnail_url = playlist_data[:thumbnail_url]
    playlist.save!

    # Track which video IDs are in the current playlist
    current_video_ids = videos_data.map { |v| v[:youtube_video_id] }

    # Remove videos no longer in the playlist
    playlist.videos.where.not(youtube_video_id: current_video_ids).destroy_all

    videos_to_enrich = []

    videos_data.each_with_index do |video_data, index|
      video = playlist.videos.find_or_initialize_by(youtube_video_id: video_data[:youtube_video_id])
      details = video_details[video_data[:youtube_video_id]] || {}

      # Only update title if not overridden
      video.title = video_data[:title] unless video.title_overridden?

      # Only update artist if not overridden
      video.artist = video_data[:artist] unless video.artist_overridden?

      # Always update these
      video.thumbnail_url = video_data[:thumbnail_url]
      video.position = index
      video.duration_seconds = details[:duration]
      video.description = details[:description]

      is_new = video.new_record?
      video.save!

      videos_to_enrich << video.id if is_new
    end

    # Queue enrichment jobs for new videos with staggered delays for MusicBrainz rate limits
    videos_to_enrich.each_with_index do |video_id, index|
      EnrichVideoMetadataJob.set(wait: index.seconds).perform_later(video_id)
    end

    playlist.reload
  end

  private

  def extract_playlist_id(url_or_id)
    return url_or_id unless url_or_id.include?("youtube.com") || url_or_id.include?("youtu.be")

    uri = URI.parse(url_or_id)
    params = URI.decode_www_form(uri.query || "").to_h
    params["list"] || url_or_id
  end

  def fetch_playlist_details
    response = get("/playlists", part: "snippet", id: @playlist_id)
    item = response["items"].first
    raise "Playlist not found: #{@playlist_id}" unless item

    snippet = item["snippet"]
    {
      title: snippet["title"],
      thumbnail_url: best_thumbnail(snippet["thumbnails"])
    }
  end

  def fetch_all_playlist_items
    videos = []
    page_token = nil

    loop do
      response = get("/playlistItems",
        part: "snippet",
        playlistId: @playlist_id,
        maxResults: 50,
        pageToken: page_token
      )

      response["items"].each do |item|
        snippet = item["snippet"]
        next if snippet["title"] == "Deleted video" || snippet["title"] == "Private video"

        parsed = VideoTitleParser.new(snippet["title"], snippet["videoOwnerChannelTitle"]).parse

        videos << {
          title: parsed[:title],
          artist: parsed[:artist],
          youtube_video_id: snippet["resourceId"]["videoId"],
          thumbnail_url: best_thumbnail(snippet["thumbnails"])
        }
      end

      page_token = response["nextPageToken"]
      break unless page_token
    end

    videos
  end

  def fetch_video_details(video_ids)
    details = {}

    video_ids.each_slice(50) do |batch|
      response = get("/videos", part: "contentDetails,snippet", id: batch.join(","))

      response["items"].each do |item|
        details[item["id"]] = {
          duration: parse_duration(item.dig("contentDetails", "duration")),
          description: item.dig("snippet", "description")
        }
      end
    end

    details
  end

  def parse_duration(iso8601)
    return 0 unless iso8601

    match = iso8601.match(/PT(?:(\d+)H)?(?:(\d+)M)?(?:(\d+)S)?/)
    return 0 unless match

    (match[1].to_i * 3600) + (match[2].to_i * 60) + match[3].to_i
  end

  def best_thumbnail(thumbnails)
    %w[maxres high medium default].each do |size|
      return thumbnails[size]["url"] if thumbnails[size]
    end
    nil
  end

  def get(path, params = {})
    params[:key] = @api_key
    uri = URI("#{BASE_URL}#{path}")
    uri.query = URI.encode_www_form(params.compact)

    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = true
    http.cert_store = OpenSSL::X509::Store.new.tap(&:set_default_paths)

    request = Net::HTTP::Get.new(uri)
    response = http.request(request)

    raise "YouTube API error: #{response.code} - #{response.body}" unless response.is_a?(Net::HTTPSuccess)

    JSON.parse(response.body)
  end
end
