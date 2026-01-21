require 'net/http'
require 'json'

class YouTube::Client
  API_BASE = 'https://www.googleapis.com/youtube/v3'

  def playlist(id)
    response = get('/playlists', part: 'snippet', id: id)
    item = response['items'].first
    raise "Playlist not found: #{id}" unless item

    YouTube::Playlist.new item
  end

  def playlist_items(playlist_id:, page_token: nil)
    response = get('/playlistItems',
      part: 'snippet',
      playlistId: playlist_id,
      maxResults: 50,
      pageToken: page_token)

    videos = response['items'].filter_map { |item| YouTube::Video.from_playlist_item item }
    [videos, response['nextPageToken']]
  end

  def videos(ids)
    details = {}

    ids.each_slice(50) do |batch|
      response = get('/videos', part: 'contentDetails,snippet', id: batch.join(','))

      response['items'].each do |item|
        video = YouTube::Video.from_video_details item
        details[video.youtube_video_id] = video
      end
    end

    details
  end

  private

  def api_key
    Rails.application.credentials.youtube_api_key
  end

  def get(path, params = {})
    params[:key] = api_key
    uri = URI("#{API_BASE}#{path}")
    uri.query = URI.encode_www_form params.compact

    http = Net::HTTP.new uri.host, uri.port
    http.use_ssl = true
    http.cert_store = OpenSSL::X509::Store.new.tap(&:set_default_paths)

    request = Net::HTTP::Get.new uri
    response = http.request request

    raise "YouTube API error: #{response.code} - #{response.body}" unless response.is_a? Net::HTTPSuccess

    JSON.parse response.body
  end
end
