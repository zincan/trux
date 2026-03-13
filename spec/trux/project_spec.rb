# frozen_string_literal: true

RSpec.describe Trux::Project do
  before do
    allow_any_instance_of(Trux::Project).to receive(:fetch_tmux_option).and_return(0)
  end

  describe ".from_flags" do
    it "builds a project from CLI flags" do
      project = described_class.from_flags(
        name: "test",
        repo: "/tmp/repo",
        windows: "editor:vim .|server:rails s"
      )
      expect(project.name).to eq("test")
      expect(project.windows.length).to eq(2)
      expect(project.windows[0].name).to eq("editor")
      expect(project.windows[1].name).to eq("server")
    end
  end

  describe "#resolve_branch" do
    it "uses explicit branch flag" do
      project = described_class.from_flags(name: "test", repo: "/tmp", branch: "my-branch")
      project.resolve_branch
      expect(project.branch).to eq("my-branch")
    end

    it "uses branch_convention with name substitution" do
      project = described_class.from_flags(name: "test", repo: "/tmp", branch_convention: "feature/<name>")
      project.resolve_branch
      expect(project.branch).to eq("feature/test")
    end

    it "falls back to project name" do
      project = described_class.from_flags(name: "test", repo: "/tmp")
      project.resolve_branch
      expect(project.branch).to eq("test")
    end
  end

  describe "#render" do
    it "generates tmux commands" do
      project = described_class.from_flags(
        name: "test",
        repo: "/tmp/repo",
        windows: "editor:vim ."
      )
      project.resolve_branch
      allow(project).to receive(:worktree_path).and_return("/tmp/worktrees/test")

      script = project.render
      expect(script).to include("tmux new-session -d -s test")
      expect(script).to include("tmux send-keys")
      expect(script).to include("vim\\ .")
      expect(script).to include("tmux attach-session -t test")
    end

    it "omits attach when no_attach is set" do
      project = described_class.from_flags(
        name: "test",
        repo: "/tmp/repo",
        windows: "shell:bash",
        no_attach: true
      )
      project.resolve_branch
      allow(project).to receive(:worktree_path).and_return("/tmp/worktrees/test")

      script = project.render
      expect(script).not_to include("tmux attach-session")
    end

    it "includes on_start command" do
      project = described_class.from_flags(
        name: "test",
        repo: "/tmp/repo",
        on_start: "echo ready"
      )
      project.resolve_branch
      allow(project).to receive(:worktree_path).and_return("/tmp/worktrees/test")

      script = project.render
      expect(script).to include("echo\\ ready")
    end
  end

  describe "#to_json_status" do
    it "returns JSON with status info" do
      project = described_class.from_flags(name: "test", repo: "/tmp/repo")
      project.resolve_branch
      allow(project).to receive(:worktree_path).and_return("/tmp/worktrees/test")

      json = JSON.parse(project.to_json_status)
      expect(json["name"]).to eq("test")
      expect(json["status"]).to eq("started")
      expect(json["tmux_session"]).to eq("test")
    end
  end

  describe ".parse_windows_flag" do
    it "parses simple windows" do
      result = described_class.send(:parse_windows_flag, "editor:vim .|server:rails s")
      expect(result.length).to eq(2)
      expect(result[0]).to eq({ "editor" => "vim ." })
      expect(result[1]).to eq({ "server" => "rails s" })
    end

    it "parses multi-pane windows" do
      result = described_class.send(:parse_windows_flag, "editor:vim .,guard")
      expect(result.length).to eq(1)
      expect(result[0]).to eq({ "editor" => { "panes" => ["vim .", "guard"] } })
    end

    it "parses windows with layout" do
      result = described_class.send(:parse_windows_flag, "editor:layout=main-vertical:vim .,guard")
      expect(result.length).to eq(1)
      expect(result[0]["editor"]["layout"]).to eq("main-vertical")
      expect(result[0]["editor"]["panes"]).to eq(["vim .", "guard"])
    end
  end
end
