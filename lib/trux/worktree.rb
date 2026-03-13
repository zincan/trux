# frozen_string_literal: true

module Trux
  class Worktree
    attr_reader :repo_path, :worktree_dir, :branch_name, :worktree_path

    def initialize(repo_path:, worktree_dir:, branch_name:)
      @repo_path = File.expand_path(repo_path)
      @worktree_dir = File.expand_path(worktree_dir)
      @branch_name = branch_name
      @worktree_path = File.join(@worktree_dir, sanitize_dirname(@branch_name))
    end

    def create!
      validate_repo!
      return @worktree_path if exists?

      FileUtils.mkdir_p(@worktree_dir)

      if local_branch_exists?
        run_git("worktree", "add", @worktree_path, @branch_name)
      elsif remote_branch_exists?
        run_git("worktree", "add", "--track", "-b", @branch_name, @worktree_path, "origin/#{@branch_name}")
      else
        run_git("worktree", "add", "-b", @branch_name, @worktree_path)
      end

      @worktree_path
    end

    def exists?
      list = self.class.list(@repo_path)
      list.any? { |wt| wt[:path] == @worktree_path }
    end

    def self.list(repo_path)
      out, _, status = Open3.capture3("git", "-C", repo_path, "worktree", "list", "--porcelain")
      return [] unless status.success?

      worktrees = []
      current = {}

      out.each_line do |line|
        line = line.strip
        if line.empty?
          worktrees << current unless current.empty?
          current = {}
        elsif line.start_with?("worktree ")
          current[:path] = line.sub("worktree ", "")
        elsif line.start_with?("HEAD ")
          current[:head] = line.sub("HEAD ", "")
        elsif line.start_with?("branch ")
          current[:branch] = line.sub("branch refs/heads/", "")
        end
      end
      worktrees << current unless current.empty?
      worktrees
    end

    private

    def sanitize_dirname(branch)
      branch.gsub("/", "-")
    end

    def validate_repo!
      _, _, status = Open3.capture3("git", "-C", @repo_path, "rev-parse", "--git-dir")
      raise Thor::Error, "Not a git repository: #{@repo_path}" unless status.success?
    end

    def local_branch_exists?
      out, _, _ = Open3.capture3("git", "-C", @repo_path, "branch", "--list", @branch_name)
      !out.strip.empty?
    end

    def remote_branch_exists?
      out, _, status = Open3.capture3("git", "-C", @repo_path, "ls-remote", "--heads", "origin", @branch_name)
      status.success? && !out.strip.empty?
    end

    def run_git(*args)
      out, err, status = Open3.capture3("git", "-C", @repo_path, *args)
      raise Thor::Error, "git #{args.join(' ')} failed: #{err}" unless status.success?

      out
    end
  end
end
