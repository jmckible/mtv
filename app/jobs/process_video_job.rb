class ProcessVideoJob < ApplicationJob
  queue_as :default

  def perform(video_id)
    video = Video.find_by(id: video_id)
    return unless video

    processor = VideoProcessor.new(video)

    # Skip if already processed
    return if video.processed_path.present? && File.exist?(processor.output_path)

    Rails.logger.info "Background processing video #{video.id}: #{video.title}"
    processor.process!
    Rails.logger.info "Finished processing video #{video.id}"
  rescue => e
    Rails.logger.error "Failed to process video #{video_id}: #{e.message}"
  end
end
