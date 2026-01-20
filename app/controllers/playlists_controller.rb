class PlaylistsController < ApplicationController
  def index
    @playlists = Playlist.where("videos_count > 0").order(created_at: :desc)
  end

  def show
    @playlist = Playlist.find(params[:id])
  end

  def new
    @playlist = Playlist.new
  end

  def create
    youtube_url = params[:playlist][:youtube_url]

    begin
      @playlist = YoutubePlaylistImporter.new(youtube_url).import
      redirect_to @playlist, notice: "Playlist imported successfully."
    rescue => e
      @playlist = Playlist.new
      flash.now[:alert] = "Import failed: #{e.message}"
      render :new, status: :unprocessable_entity
    end
  end

  def play
    @playlist = Playlist.find(params[:id])
    render layout: "player"
  end

  def sync
    @playlist = Playlist.find(params[:id])
    YoutubePlaylistImporter.new(@playlist.youtube_playlist_id).import
    redirect_to @playlist, notice: "Playlist synced from YouTube."
  rescue => e
    redirect_to @playlist, alert: "Sync failed: #{e.message}"
  end

  def destroy
    @playlist = Playlist.find(params[:id])
    @playlist.destroy
    redirect_to root_path, notice: "Playlist deleted."
  end
end
