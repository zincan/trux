# frozen_string_literal: true

module Trux
  class Pane
    attr_reader :index, :project, :window, :commands

    def initialize(index, project, window, *commands)
      @index = index
      @project = project
      @window = window
      @commands = commands.flatten.compact
    end

    def tmux_commands
      cmds = []
      cmds << tmux_split_command if @index > 0
      cmds << tmux_pre_window_command
      cmds.concat(tmux_send_commands)
      cmds.compact
    end

    private

    def tmux_split_command
      "tmux split-window -t #{Shellwords.escape(window_target)} -c #{root}"
    end

    def tmux_send_commands
      @commands.map do |cmd|
        "tmux send-keys -t #{Shellwords.escape(pane_target)} #{Shellwords.escape(cmd)} C-m"
      end
    end

    def tmux_pre_window_command
      return nil unless @project.pre_window

      "tmux send-keys -t #{Shellwords.escape(pane_target)} #{Shellwords.escape(@project.pre_window)} C-m"
    end

    def pane_target
      "#{@project.name}:#{@window.index + @project.base_window_index}.#{@index + @project.base_pane_index}"
    end

    def window_target
      "#{@project.name}:#{@window.index + @project.base_window_index}"
    end

    def root
      Shellwords.escape(@window.root || @project.worktree_path)
    end
  end
end
