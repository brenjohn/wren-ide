"""IPython startup for nvim-tmux-ide.

- Forces a non-interactive matplotlib backend and makes plt.show() save every open
  figure to ./_plots/NNN.png (override dir with $IDE_PLOT_DIR) and print the path.
  View with `ide-plot` or <leader>v in nvim.
- Enables %autoreload so edited modules are picked up (like Spyder's UMR).
"""


def _ide_setup():
    import os

    try:
        ip = get_ipython()  # noqa: F821
        ip.run_line_magic("load_ext", "autoreload")
        ip.run_line_magic("autoreload", "2")
    except Exception:
        pass

    try:
        import matplotlib

        matplotlib.use("Agg")
        import matplotlib.pyplot as plt
    except Exception:
        return

    plot_dir = os.environ.get("IDE_PLOT_DIR", "_plots")

    def _next_index():
        try:
            nums = [int(os.path.splitext(f)[0]) for f in os.listdir(plot_dir)
                    if os.path.splitext(f)[0].isdigit()]
        except OSError:
            nums = []
        return max(nums, default=0) + 1

    def ide_show(*args, **kwargs):
        os.makedirs(plot_dir, exist_ok=True)
        for num in plt.get_fignums():
            path = os.path.join(plot_dir, "%03d.png" % _next_index())
            plt.figure(num).savefig(path, dpi=110, bbox_inches="tight")
            print("[plot saved] " + os.path.abspath(path))
        plt.close("all")

    plt.show = ide_show


_ide_setup()
del _ide_setup
