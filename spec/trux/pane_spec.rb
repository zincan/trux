# frozen_string_literal: true

RSpec.describe Trux::Pane do
  let(:project) do
    instance_double(Trux::Project,
      name: "test",
      worktree_path: "/tmp/wt",
      pre_window: nil,
      base_window_index: 0,
      base_pane_index: 0
    )
  end

  let(:window) do
    instance_double(Trux::Window,
      index: 0,
      root: "/tmp/wt"
    )
  end

  describe "#tmux_commands" do
    it "generates send-keys for commands" do
      pane = described_class.new(0, project, window, "vim .")
      cmds = pane.tmux_commands
      expect(cmds.any? { |c| c.include?("send-keys") && c.include?("vim") }).to be true
    end

    it "does not split for index 0" do
      pane = described_class.new(0, project, window, "bash")
      cmds = pane.tmux_commands
      expect(cmds.none? { |c| c.include?("split-window") }).to be true
    end

    it "splits for index > 0" do
      pane = described_class.new(1, project, window, "bash")
      cmds = pane.tmux_commands
      expect(cmds.any? { |c| c.include?("split-window") }).to be true
    end

    it "includes pre_window command when set" do
      proj = instance_double(Trux::Project,
        name: "test",
        worktree_path: "/tmp/wt",
        pre_window: "source .env",
        base_window_index: 0,
        base_pane_index: 0
      )
      pane = described_class.new(0, proj, window, "bash")
      cmds = pane.tmux_commands
      expect(cmds.any? { |c| c.include?("source\\ .env") }).to be true
    end
  end
end
