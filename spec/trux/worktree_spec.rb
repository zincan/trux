# frozen_string_literal: true

RSpec.describe Trux::Worktree do
  around do |example|
    Dir.mktmpdir do |dir|
      @tmpdir = dir
      @repo = File.join(dir, "repo")
      @worktree_dir = File.join(dir, "worktrees")

      # Set up a real git repo
      system("git", "-C", dir, "init", "repo", "--initial-branch", "main", out: File::NULL, err: File::NULL)
      system("git", "-C", @repo, "config", "user.email", "test@test.com")
      system("git", "-C", @repo, "config", "user.name", "Test")
      File.write(File.join(@repo, "README.md"), "hello")
      system("git", "-C", @repo, "add", ".", out: File::NULL, err: File::NULL)
      system("git", "-C", @repo, "commit", "-m", "init", out: File::NULL, err: File::NULL)

      example.run
    end
  end

  describe "#create!" do
    it "creates a worktree for a new branch" do
      wt = described_class.new(repo_path: @repo, worktree_dir: @worktree_dir, branch_name: "feature/test")
      path = wt.create!
      expect(File.directory?(path)).to be true
      expect(path).to eq(File.join(@worktree_dir, "feature-test"))
    end

    it "creates a worktree for an existing local branch" do
      system("git", "-C", @repo, "branch", "existing", out: File::NULL, err: File::NULL)
      wt = described_class.new(repo_path: @repo, worktree_dir: @worktree_dir, branch_name: "existing")
      path = wt.create!
      expect(File.directory?(path)).to be true
    end

    it "is idempotent" do
      wt = described_class.new(repo_path: @repo, worktree_dir: @worktree_dir, branch_name: "idempotent")
      path1 = wt.create!
      path2 = wt.create!
      expect(path1).to eq(path2)
    end

    it "raises for non-git directory" do
      wt = described_class.new(repo_path: @tmpdir, worktree_dir: @worktree_dir, branch_name: "test")
      expect { wt.create! }.to raise_error(Thor::Error, /Not a git repository/)
    end
  end

  describe "#exists?" do
    it "returns false before creation" do
      wt = described_class.new(repo_path: @repo, worktree_dir: @worktree_dir, branch_name: "new-branch")
      expect(wt.exists?).to be false
    end

    it "returns true after creation" do
      wt = described_class.new(repo_path: @repo, worktree_dir: @worktree_dir, branch_name: "created")
      wt.create!
      expect(wt.exists?).to be true
    end
  end

  describe ".list" do
    it "lists worktrees for a repo" do
      list = described_class.list(@repo)
      expect(list).not_to be_empty
      expect(list.first[:path]).to eq(@repo)
    end
  end

  describe "sanitize_dirname" do
    it "replaces slashes with dashes" do
      wt = described_class.new(repo_path: @repo, worktree_dir: @worktree_dir, branch_name: "feat/my-branch")
      expect(wt.worktree_path).to end_with("feat-my-branch")
    end
  end
end
