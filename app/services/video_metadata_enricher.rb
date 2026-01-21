class VideoMetadataEnricher
  def initialize(video)
    @video = video
  end

  def enrich!
    parse_youtube_description
    fetch_musicbrainz_data if should_fetch_musicbrainz?
    @video.save! if @video.changed?
  end

  private

  def parse_youtube_description
    return if @video.description.blank?

    parsed = YoutubeDescriptionParser.new(@video.description).parse

    @video.album = parsed[:album] if parsed[:album].present? && !@video.album_overridden?
    @video.director = parsed[:director] if parsed[:director].present? && !@video.director_overridden?
  end

  def should_fetch_musicbrainz?
    @video.album.blank? && !@video.album_overridden? && @video.artist.present?
  end

  def fetch_musicbrainz_data
    result = MusicbrainzClient.new.find_recording(
      artist: @video.artist,
      title: @video.title
    )

    @video.album = result[:album] if result[:album].present?
  rescue MusicbrainzClient::Error => e
    Rails.logger.warn("MusicBrainz lookup failed for #{@video.id}: #{e.message}")
  end
end
