# frozen_string_literal: true

RSpec.describe Trux::Doctor do
  describe ".check_all" do
    it "returns a hash of checks" do
      results = described_class.check_all
      expect(results).to have_key(:git)
      expect(results).to have_key(:tmux)
      expect(results).to have_key(:editor)
      expect(results).to have_key(:shell)
    end

    it "each check has ok and detail keys" do
      results = described_class.check_all
      results.each do |_, check|
        expect(check).to have_key(:ok)
        expect(check).to have_key(:detail)
      end
    end
  end
end
