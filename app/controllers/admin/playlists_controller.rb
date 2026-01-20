module Admin
  class PlaylistsController < ApplicationController
    before_action :set_playlist, only: [:show, :edit, :update, :destroy, :sync]

    def index
      @playlists = Playlist.order(created_at: :desc)
    end

    def show
    end

    def new
      @playlist = Playlist.new
    end

    def create
      youtube_url = params[:playlist][:youtube_url]

      begin
        @playlist = YoutubePlaylistImporter.new(youtube_url).import
        redirect_to admin_playlist_path(@playlist), notice: "Playlist imported successfully."
      rescue => e
        @playlist = Playlist.new
        flash.now[:alert] = "Import failed: #{e.message}"
        render :new, status: :unprocessable_entity
      end
    end

    def edit
    end

    def update
      if @playlist.update(playlist_params)
        redirect_to admin_playlist_path(@playlist), notice: "Playlist updated."
      else
        render :edit, status: :unprocessable_entity
      end
    end

    def destroy
      @playlist.destroy
      redirect_to admin_playlists_path, notice: "Playlist deleted."
    end

    def sync
      YoutubePlaylistImporter.new(@playlist.youtube_playlist_id).import
      redirect_to admin_playlist_path(@playlist), notice: "Playlist synced from YouTube."
    rescue => e
      redirect_to admin_playlist_path(@playlist), alert: "Sync failed: #{e.message}"
    end

    private

    def set_playlist
      @playlist = Playlist.find(params[:id])
    end

    def playlist_params
      params.require(:playlist).permit(:title, :thumbnail_url)
    end
  end
end
