# frozen_string_literal: true

RSpec.describe Trux::Cli do
  describe "version" do
    it "outputs the version" do
      expect { Trux::Cli.start(["version"]) }.to output(/#{Trux::VERSION}/).to_stdout
    end
  end

  describe "banner" do
    it "displays skateboard ascii art" do
      expect { Trux::Cli.start(["version"]) }.to output(/trux/).to_stdout
      expect { Trux::Cli.start(["version"]) }.to output(/\|o_\| \|_o\|/).to_stdout
    end

    it "skips banner for --json output" do
      allow(Trux::Config).to receive(:project_list).and_return(%w[app1])
      expect { Trux::Cli.start(["list", "--json"]) }.not_to output(/\|o_\| \|_o\|/).to_stdout
    end
  end

  describe "list" do
    it "outputs available templates" do
      allow(Trux::Config).to receive(:project_list).and_return(%w[app1 app2])
      expect { Trux::Cli.start(["list"]) }.to output(/app1.*app2/m).to_stdout
    end

    it "outputs JSON with --json flag" do
      allow(Trux::Config).to receive(:project_list).and_return(%w[app1])
      expect { Trux::Cli.start(["list", "--json"]) }.to output(/\["app1"\]/).to_stdout
    end
  end

  describe "doctor" do
    it "runs without error" do
      expect { Trux::Cli.start(["doctor"]) }.to output(/git/).to_stdout
    end
  end
end
