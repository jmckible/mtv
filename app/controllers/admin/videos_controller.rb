module Admin
  class VideosController < ApplicationController
    before_action :set_playlist
    before_action :set_video

    def edit
    end

    def update
      set_override_flags
      if @video.update(video_params)
        redirect_to admin_playlist_path(@playlist), notice: "Video updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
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
      params.require(:video).permit(:title, :artist)
    end

    def set_override_flags
      @video.title_overridden = true if params[:video][:title] != @video.title
      @video.artist_overridden = true if params[:video][:artist] != @video.artist
    end
  end
end
