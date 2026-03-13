# frozen_string_literal: true

module Trux
  class Window
    attr_reader :name, :index, :layout, :panes

    def initialize(yaml, index, project)
      @index = index
      @project = project
      parse_yaml(yaml)
      build_panes
    end

    def tmux_commands
      cmds = []
      cmds << tmux_new_window_command if @index > 0
      @panes.each { |pane| cmds.concat(pane.tmux_commands) }
      cmds << tmux_layout_command if @layout
      cmds.compact
    end

    def root
      @project.worktree_path
    end

    private

    def parse_yaml(yaml)
      case yaml
      when String
        parts = yaml.split(":", 2)
        if parts.length == 2
          @name = parts[0].strip
          @pane_configs = [parts[1].strip]
        else
          @name = yaml.strip
          @pane_configs = []
        end
        @layout = nil
      when Hash
        @name = yaml.keys.first.to_s
        value = yaml.values.first
        case value
        when String
          @pane_configs = [value]
          @layout = nil
        when Hash
          @layout = value["layout"]
          @pane_configs = Array(value["panes"] || [])
        when nil
          @pane_configs = []
          @layout = nil
        end
      end
    end

    def build_panes
      if @pane_configs.empty?
        @panes = [Pane.new(0, @project, self)]
      else
        @panes = @pane_configs.each_with_index.map do |cmds, i|
          Pane.new(i, @project, self, *Array(cmds))
        end
      end
    end

    def tmux_new_window_command
      "tmux new-window -t #{Shellwords.escape(@project.name)} -n #{Shellwords.escape(@name)} -c #{Shellwords.escape(root)}"
    end

    def tmux_layout_command
      "tmux select-layout -t #{Shellwords.escape(window_target)} #{Shellwords.escape(@layout)}"
    end

    def window_target
      "#{@project.name}:#{@index + @project.base_window_index}"
    end
  end
end
