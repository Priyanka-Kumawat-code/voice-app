class CreateTranscriptions < ActiveRecord::Migration[7.2]
  def change
    create_table :transcriptions do |t|
      t.text :raw_text
      t.text :summary
      t.string :status

      t.timestamps
    end
  end
end
