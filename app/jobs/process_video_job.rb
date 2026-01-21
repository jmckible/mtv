class ProcessVideoJob < ApplicationJob
  queue_as :default

  def perform(video_id)
    video = Video.find_by(id: video_id)
    return unless video

    # Skip if already processed
    return if video.processed? && File.exist?(video.output_path)

    Rails.logger.info "Background processing video #{video.id}: #{video.title}"
    video.process!
    Rails.logger.info "Finished processing video #{video.id}"
  rescue StandardError => e
    Rails.logger.error "Failed to process video #{video_id}: #{e.message}"
  end
end
