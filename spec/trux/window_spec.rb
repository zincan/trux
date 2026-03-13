# frozen_string_literal: true

RSpec.describe Trux::Window do
  let(:project) do
    proj = instance_double(Trux::Project,
      name: "test",
      worktree_path: "/tmp/wt",
      pre_window: nil,
      base_window_index: 0,
      base_pane_index: 0
    )
    proj
  end

  describe "string YAML form" do
    it "parses 'name: command' format" do
      window = described_class.new("server: rails s", 1, project)
      expect(window.name).to eq("server")
      cmds = window.tmux_commands
      expect(cmds.first).to include("tmux new-window")
      expect(cmds.any? { |c| c.include?("rails\\ s") }).to be true
    end
  end

  describe "hash YAML form" do
    it "parses hash with layout and panes" do
      yaml = { "editor" => { "layout" => "main-vertical", "panes" => ["vim .", "guard"] } }
      window = described_class.new(yaml, 1, project)
      expect(window.name).to eq("editor")
      expect(window.layout).to eq("main-vertical")
      expect(window.panes.length).to eq(2)
      cmds = window.tmux_commands
      expect(cmds.any? { |c| c.include?("select-layout") }).to be true
    end

    it "parses hash with string value" do
      yaml = { "console" => "rails c" }
      window = described_class.new(yaml, 0, project)
      expect(window.name).to eq("console")
      expect(window.panes.length).to eq(1)
    end
  end

  describe "index 0 window" do
    it "does not generate new-window command" do
      window = described_class.new("shell: bash", 0, project)
      cmds = window.tmux_commands
      expect(cmds.none? { |c| c.include?("new-window") }).to be true
    end
  end
end
