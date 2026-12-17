module Diagnostics
  # The finalists' affirmations, shuffled so the candidate cannot tell which career each one targets.
  # The order is seeded by the diagnostic id, so it stays the same when the page is reloaded.
  class AffirmationDeck
    Item = Data.define(:career_id, :index, :text)

    def initialize(diagnostic, careers)
      @diagnostic = diagnostic
      @careers = careers
    end

    def items
      all = @careers.flat_map do |career|
        career.affirmations.each_with_index.map { |text, index| Item.new(career_id: career.id, index: index, text: text) }
      end
      all.shuffle(random: Random.new(seed))
    end

    private

    def seed
      @diagnostic.id.to_s.delete("-").to_i(16)
    end
  end
end
