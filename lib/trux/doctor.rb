# frozen_string_literal: true

module Trux
  module Doctor
    class << self
      def check_all
        {
          git: check_git,
          tmux: check_tmux,
          editor: check_editor,
          shell: check_shell
        }
      end

      private

      def check_git
        if system("type git > /dev/null 2>&1")
          { ok: true, detail: git_version }
        else
          { ok: false, detail: "git not found" }
        end
      end

      def check_tmux
        if system("type tmux > /dev/null 2>&1")
          { ok: true, detail: tmux_version }
        else
          { ok: false, detail: "tmux not found" }
        end
      end

      def check_editor
        editor = ENV["EDITOR"].to_s
        if editor.empty?
          { ok: false, detail: "$EDITOR not set" }
        else
          { ok: true, detail: editor }
        end
      end

      def check_shell
        shell = ENV["SHELL"].to_s
        if shell.empty?
          { ok: false, detail: "$SHELL not set" }
        else
          { ok: true, detail: shell }
        end
      end

      def git_version
        `git --version 2>/dev/null`.strip
      end

      def tmux_version
        `tmux -V 2>/dev/null`.strip
      end
    end
  end
end
