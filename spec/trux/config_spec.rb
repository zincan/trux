# frozen_string_literal: true

RSpec.describe Trux::Config do
  let(:config_dir) { Dir.mktmpdir }

  before do
    allow(Trux::Config).to receive(:directory).and_return(config_dir)
  end

  after do
    FileUtils.rm_rf(config_dir)
  end

  describe ".project_list" do
    it "returns empty array when no templates exist" do
      expect(Trux::Config.project_list).to eq([])
    end

    it "lists yml templates" do
      File.write(File.join(config_dir, "myapp.yml"), "name: myapp")
      File.write(File.join(config_dir, "other.yaml"), "name: other")
      expect(Trux::Config.project_list).to eq(%w[myapp other])
    end

    it "excludes dotfiles" do
      File.write(File.join(config_dir, ".sessions.json"), "{}")
      expect(Trux::Config.project_list).to eq([])
    end
  end

  describe ".project" do
    it "returns path for existing yml template" do
      path = File.join(config_dir, "myapp.yml")
      File.write(path, "name: myapp")
      expect(Trux::Config.project("myapp")).to eq(path)
    end

    it "returns nil for missing template" do
      expect(Trux::Config.project("missing")).to be_nil
    end
  end

  describe ".exists?" do
    it "returns true for existing template" do
      File.write(File.join(config_dir, "myapp.yml"), "name: myapp")
      expect(Trux::Config.exists?("myapp")).to be true
    end

    it "returns false for missing template" do
      expect(Trux::Config.exists?("missing")).to be false
    end
  end

  describe ".validate!" do
    it "raises for missing template" do
      expect { Trux::Config.validate!("missing") }.to raise_error(Thor::Error, /not found/)
    end

    it "does not raise for existing template" do
      File.write(File.join(config_dir, "myapp.yml"), "name: myapp")
      expect { Trux::Config.validate!("myapp") }.not_to raise_error
    end
  end

  describe "session tracking" do
    before do
      allow(Trux::Config).to receive(:tmux_sessions).and_return(["mysession"])
    end

    it "saves and loads sessions" do
      Trux::Config.save_session("mysession", { "branch" => "main" })
      sessions = Trux::Config.load_sessions
      expect(sessions["mysession"]["branch"]).to eq("main")
    end

    it "prunes dead sessions" do
      Trux::Config.save_session("mysession", { "branch" => "main" })
      Trux::Config.save_session("dead", { "branch" => "old" })
      sessions = Trux::Config.load_sessions
      expect(sessions).to have_key("mysession")
      expect(sessions).not_to have_key("dead")
    end
  end
end
