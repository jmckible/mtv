class YouTube::Video
  attr_reader :youtube_video_id, :title, :artist, :thumbnail_url
  attr_accessor :duration_seconds, :description

  def self.from_playlist_item(api_item)
    snippet = api_item['snippet']
    return nil if ['Deleted video', 'Private video'].include? snippet['title']

    parsed = VideoTitleParser.new(snippet['title'], snippet['videoOwnerChannelTitle']).parse

    new(
      youtube_video_id: snippet['resourceId']['videoId'],
      title: parsed[:title],
      artist: parsed[:artist],
      thumbnail_url: YouTube.best_thumbnail(snippet['thumbnails'])
    )
  end

  def self.from_video_details(api_item)
    new(
      youtube_video_id: api_item['id'],
      duration_seconds: YouTube.parse_duration(api_item.dig('contentDetails', 'duration')),
      description: api_item.dig('snippet', 'description')
    )
  end

  def initialize(youtube_video_id:, title: nil, artist: nil, thumbnail_url: nil, duration_seconds: nil, description: nil)
    @youtube_video_id  = youtube_video_id
    @title             = title
    @artist            = artist
    @thumbnail_url     = thumbnail_url
    @duration_seconds  = duration_seconds
    @description       = description
  end
end
