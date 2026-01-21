module Admin
  class VideosController < ApplicationController
    before_action :set_playlist
    before_action :set_video

    def edit
    end

    def update
      set_override_flags
      chyron_changed = title_or_artist_changed?

      if @video.update(video_params)
        expire_processed_video if chyron_changed
        redirect_to admin_playlist_path(@playlist), notice: "Video updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      expire_processed_video
      @video.destroy
      redirect_to admin_playlist_path(@playlist), notice: "Video removed."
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
      return unless @video.processed_path.present?

      path = VideoProcessor::STORAGE_DIR.join(@video.processed_path)
      FileUtils.rm_f(path) if File.exist?(path)
      @video.update_column(:processed_path, nil)
    end
  end
end
