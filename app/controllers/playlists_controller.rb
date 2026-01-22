class PlaylistsController < ApplicationController
  def index
    @playlists = Playlist.where('videos_count > 0').order(Arel.sql('last_played_at DESC NULLS LAST'))
    fresh_when @playlists unless Rails.env.development?
  end

  def show
    @playlist = Playlist.find params[:id]
    fresh_when @playlist unless Rails.env.development?
  end

  def new
    @playlist = Playlist.new
  end

  def create
    youtube_url = params[:playlist][:youtube_url]

    begin
      @playlist = Playlist.import_from_youtube youtube_url
      redirect_to @playlist, notice: 'Playlist imported successfully.'
    rescue StandardError => e
      @playlist = Playlist.new
      flash.now[:alert] = "Import failed: #{e.message}"
      render :new, status: :unprocessable_content
    end
  end

  def play
    @playlist = Playlist.find params[:id]
    return if !Rails.env.development? && fresh_when(@playlist)
    @playlist.touch :last_played_at
    head :ok
  end

  def sync
    @playlist = Playlist.find params[:id]
    @playlist.sync
    redirect_to @playlist, notice: 'Playlist synced from YouTube.'
  rescue StandardError => e
    redirect_to @playlist, alert: "Sync failed: #{e.message}"
  end

  def enrich
    @playlist = Playlist.find params[:id]

    # Clear non-overridden album/director data and re-enrich
    @playlist.videos.each_with_index do |video, index|
      video.album = nil unless video.album_overridden?
      video.director = nil unless video.director_overridden?
      video.save! if video.changed?

      EnrichVideoMetadataJob.set(wait: index.seconds).perform_later video.id
    end

    redirect_to @playlist, notice: "Enrichment started for #{@playlist.videos.count} videos."
  end

  def clear_cache
    @playlist = Playlist.find params[:id]
    cleared = 0

    @playlist.videos.where.not(processed_path: nil).find_each do |video|
      path = Video::Processable::STORAGE_DIR.join video.processed_path
      FileUtils.rm_f path
      video.update_column :processed_path, nil
      cleared += 1
    end

    redirect_to @playlist, notice: "Cleared #{cleared} cached videos."
  end

  def edit
    @playlist = Playlist.find params[:id]
  end

  def update
    @playlist = Playlist.find params[:id]
    if @playlist.update playlist_params
      redirect_to @playlist, notice: 'Playlist updated.'
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @playlist = Playlist.find params[:id]
    @playlist.destroy
    redirect_to root_path, notice: 'Playlist deleted.'
  end

  private

  def playlist_params
    params.require(:playlist).permit(:title, :thumbnail_url)
  end
end
