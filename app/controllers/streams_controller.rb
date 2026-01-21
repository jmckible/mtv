class StreamsController < ApplicationController
  def show
    video = Video.find(params[:id])
    processor = VideoProcessor.new(video)

    # Check if ready
    unless video.processed_path.present? && File.exist?(processor.output_path)
      # Queue for processing if not already queued
      ProcessVideoJob.perform_later(video.id)
      render json: { status: "processing" }, status: :accepted
      return
    end

    # Queue processing of next video in playlist
    queue_next_video(video)

    # Redirect to static file (proper range request support)
    redirect_to "/videos/#{processor.output_filename}", allow_other_host: false
  rescue VideoProcessor::Error, InvidiousClient::Error => e
    render json: { error: e.message }, status: :service_unavailable
  end

  def status
    video = Video.find(params[:id])
    processor = VideoProcessor.new(video)

    if video.processed_path.present? && File.exist?(processor.output_path)
      render json: { status: "ready" }
    else
      render json: { status: "processing" }
    end
  end

  private

  def queue_next_video(current_video)
    next_video = current_video.playlist.videos
                              .where("position > ?", current_video.position)
                              .order(:position)
                              .first

    return unless next_video

    # Skip if already processed
    processor = VideoProcessor.new(next_video)
    return if next_video.processed_path.present? && File.exist?(processor.output_path)

    ProcessVideoJob.perform_later(next_video.id)
  end
end
