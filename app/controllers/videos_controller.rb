class VideosController < ApplicationController
  before_action :set_playlist
  before_action :set_video

  def edit
  end

  def stream
    url = YtDlpClient.new(@video.youtube_video_id).stream_url
    render json: { url: url }
  rescue YtDlpClient::Error => e
    render json: { error: e.message }, status: :service_unavailable
  end

  def update
    set_override_flags
    chyron_changed = title_or_artist_changed?

    if @video.update(video_params)
      expire_processed_video if chyron_changed
      redirect_to @playlist, notice: "Video updated."
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    expire_processed_video
    @video.destroy
    redirect_to @playlist, notice: "Video removed."
  end

  def reprocess
    expire_processed_video
    ProcessVideoJob.perform_later(@video.id)
    redirect_to @playlist, notice: "Video queued for reprocessing."
  end

  private

  def set_playlist
    @playlist = Playlist.find(params[:playlist_id])
  end

  def set_video
    @video = @playlist.videos.find(params[:id])
  end

  def video_params
    params.require(:video).permit(:title, :artist, :album, :director)
  end

  def set_override_flags
    @video.title_overridden = true if params[:video][:title] != @video.title
    @video.artist_overridden = true if params[:video][:artist] != @video.artist
    @video.album_overridden = true if params[:video][:album] != @video.album
    @video.director_overridden = true if params[:video][:director] != @video.director
  end

  def title_or_artist_changed?
    params[:video][:title] != @video.title || params[:video][:artist] != @video.artist
  end

  def expire_processed_video
    return if @video.processed_path.blank?

    path = Video::Processable::STORAGE_DIR.join(@video.processed_path)
    FileUtils.rm_f(path)
    @video.update_column(:processed_path, nil)
  end
end
