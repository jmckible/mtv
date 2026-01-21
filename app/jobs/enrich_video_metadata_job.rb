class EnrichVideoMetadataJob < ApplicationJob
  queue_as :default

  def perform(video_id)
    video = Video.find_by(id: video_id)
    return unless video

    video.enrich!
  rescue StandardError => e
    Rails.logger.error "Failed to enrich metadata for video #{video_id}: #{e.message}"
  end
end
