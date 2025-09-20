class Transcription < ApplicationRecord
  has_one_attached :audio

  enum status: { pending: 'pending', processing: 'processing', done: 'done', failed: 'failed' }, _suffix: true

  after_initialize do
    self.status ||= 'pending'
  end
end

