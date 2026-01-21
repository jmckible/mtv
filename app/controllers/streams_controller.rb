class StreamsController < ApplicationController
  def show
    video = Video.find params[:id]

    # Check if ready
    unless video.processed? && File.exist?(video.output_path)
      # Queue for processing if not already queued
      ProcessVideoJob.perform_later video.id
      render json: { status: 'processing' }, status: :accepted
      return
    end

    # Queue processing of next video in playlist
    queue_next_video video

    # Redirect to static file (proper range request support)
    # Query param busts browser cache when video is reprocessed
    redirect_to "/rendered/#{video.output_filename}?v=#{video.updated_at.to_i}", allow_other_host: false
  rescue Video::Processable::ProcessingError, YouTube::Stream::Error => e
    render json: { error: e.message }, status: :service_unavailable
  end

  def status
    video = Video.find params[:id]

    if video.processed? && File.exist?(video.output_path)
      render json: { status: 'ready' }
    else
      render json: { status: 'processing' }
    end
  end

  private

  def queue_next_video(current_video)
    next_video = current_video.playlist.videos
                              .where(position: (current_video.position + 1)..)
                              .order(:position)
                              .first

    return unless next_video

    # Skip if already processed
    return if next_video.processed? && File.exist?(next_video.output_path)

    ProcessVideoJob.perform_later next_video.id
  end
end
