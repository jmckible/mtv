module Playlist::Importable
  extend ActiveSupport::Concern

  class_methods do
    def import_from_youtube(url)
      playlist_id = extract_playlist_id url
      playlist = find_or_initialize_by youtube_playlist_id: playlist_id
      playlist.sync
      playlist
    end

    private

    def extract_playlist_id(url)
      uri = URI.parse url
      params = URI.decode_www_form(uri.query || '').to_h
      params['list'] || url
    end
  end

  def sync
    client = ::YouTube::Client.new
    yt_playlist = client.playlist youtube_playlist_id
    yt_videos = fetch_all_videos client
    video_details = client.videos yt_videos.map(&:youtube_video_id)

    update_playlist_attributes yt_playlist
    sync_videos yt_videos, video_details
    reload
  end

  private

  def fetch_all_videos(client)
    all_videos = []
    page_token = nil

    loop do
      videos, page_token = client.playlist_items playlist_id: youtube_playlist_id, page_token: page_token
      all_videos.concat videos
      break unless page_token
    end

    all_videos
  end

  def update_playlist_attributes(yt_playlist)
    self.title = yt_playlist.title
    self.thumbnail_url = yt_playlist.thumbnail_url
    save!
  end

  def sync_videos(yt_videos, video_details)
    current_video_ids = yt_videos.map(&:youtube_video_id)
    videos.where.not(youtube_video_id: current_video_ids).destroy_all

    videos_to_enrich = []

    yt_videos.each_with_index do |yt_video, index|
      video = videos.find_or_initialize_by youtube_video_id: yt_video.youtube_video_id
      details = video_details[yt_video.youtube_video_id]

      video.title            = yt_video.title         unless video.title_overridden?
      video.artist           = yt_video.artist        unless video.artist_overridden?
      video.thumbnail_url    = yt_video.thumbnail_url
      video.position         = index
      video.duration_seconds = details&.duration_seconds
      video.description      = details&.description

      is_new = video.new_record?
      video.save!

      videos_to_enrich << video.id if is_new
    end

    videos_to_enrich.each_with_index do |video_id, index|
      EnrichVideoMetadataJob.set(wait: index.seconds).perform_later video_id
    end
  end
end
