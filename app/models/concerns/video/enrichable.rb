module Video::Enrichable
  extend ActiveSupport::Concern

  def enrich!
    parse_youtube_description
    fetch_musicbrainz_data if needs_musicbrainz_lookup?
    save! if changed?
  end

  def needs_musicbrainz_lookup?
    album.blank? && !album_overridden? && artist.present?
  end

  private

  def parse_youtube_description
    return if description.blank?

    parsed = YoutubeDescriptionParser.new(description).parse

    self.album    = parsed[:album]    if parsed[:album].present?    && !album_overridden?
    self.director = parsed[:director] if parsed[:director].present? && !director_overridden?
  end

  def fetch_musicbrainz_data
    result = MusicbrainzClient.new.find_recording(
      artist: artist,
      title: title
    )

    self.album = result[:album] if result[:album].present?
  rescue MusicbrainzClient::Error => e
    Rails.logger.warn("MusicBrainz lookup failed for #{id}: #{e.message}")
  end
end
