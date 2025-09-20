class TranscriptionsController < ApplicationController
  protect_from_forgery except: [:create] # because audio upload may be via fetch; in production use proper CSRF token handling

  def new
    # renders the /transcribe page (view below)
  end

  def create
    @transcription = Transcription.create!(status: 'processing')

    if params.dig(:transcription, :audio).present?
      @transcription.audio.attach(params[:transcription][:audio])
    elsif params[:raw_text].present?
      # Accept raw text directly (useful for dev/testing)
      @transcription.update!(raw_text: params[:raw_text])
    end

    # Enqueue background job to process the audio & summarize
    TranscriptionProcessingJob.perform_later(@transcription.id)

    render json: { id: @transcription.id }, status: :accepted
  rescue => e
    Rails.logger.error("Error creating transcription: #{e.message}\n#{e.backtrace.join("\n")}")
    render json: { error: e.message }, status: :unprocessable_entity
  end

  def show
    @transcription = Transcription.find(params[:id])
    render json: {
      id: @transcription.id,
      raw_text: @transcription.raw_text,
      summary: @transcription.summary,
      status: @transcription.status
    }
  end

  # alias endpoint
  def summary
    show
  end
end
