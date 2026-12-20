{ pkgs, lib, config, ... }:
let
  papirusPlaces = "/etc/profiles/per-user/${config.home.username}/share/icons/Papirus-Dark/64x64/places";

  sidebarIcons = {
    xsi-user-home-symbolic = "places/user-blue-home";
    xsi-user-desktop-symbolic = "places/user-indigo-desktop";
    xsi-folder-documents-symbolic = "places/folder-yellow-documents";
    xsi-folder-download-symbolic = "places/folder-green-download";
    xsi-folder-music-symbolic = "places/folder-pink-music";
    xsi-folder-pictures-symbolic = "places/folder-violet-pictures";
    xsi-folder-videos-symbolic = "places/folder-red-videos";
    xsi-folder-symbolic = "places/folder-bluegrey";
    xsi-user-trash-symbolic = "places/user-trash";
    xsi-user-trash-full-symbolic = "places/user-trash-full";
    xsi-drive-harddisk-symbolic = "devices/drive-harddisk";
    xsi-computer-symbolic = "devices/computer";
    xsi-network-workgroup-symbolic = "places/network-workgroup";
  };

  # plain PNGs under the -symbolic names so GTK doesn't recolor them to the foreground color
  coloredSidebarIcons = pkgs.runCommand "nemo-colored-sidebar-icons" { nativeBuildInputs = [ pkgs.librsvg ]; } ''
    src=${pkgs.papirus-icon-theme}/share/icons/Papirus-Dark
    mkdir -p $out/16x16/places $out/16x16@2x/places
    ${lib.concatStringsSep "\n" (lib.mapAttrsToList (name: icon: ''
      rsvg-convert -w 16 -h 16 $src/22x22/${icon}.svg -o $out/16x16/places/${name}.png
      rsvg-convert -w 32 -h 32 $src/32x32/${icon}.svg -o $out/16x16@2x/places/${name}.png
    '') sidebarIcons)}
  '';
in
{
  home = {
    file = {
      ".local/share/icons/Papirus-Dark" = {
        source = coloredSidebarIcons;
        recursive = true;
      };

      # Packet Quick Share plugin — uses Gio.DBusProxy instead of dbus-python (not in nemo's python path)
      ".local/share/nemo-python/extensions/packet_nemo.py".text = ''
        import sys
        import gi
        gi.require_version("GLib", "2.0")
        gi.require_version("Gio", "2.0")
        gi.require_version("GObject", "2.0")
        gi.require_version("Nemo", "3.0")
        from gi.repository import Gio, GLib, GObject, Nemo


        APP_ID = "io.github.nozwock.Packet"


        def send_files(paths):
            try:
                proxy = Gio.DBusProxy.new_for_bus_sync(
                    Gio.BusType.SESSION,
                    Gio.DBusProxyFlags.NONE,
                    None,
                    APP_ID,
                    f"/{APP_ID.replace('.', '/')}/Share",
                    "org.gtk.Actions",
                    None,
                )
                proxy.call_sync(
                    "Activate",
                    GLib.Variant("(sava{sv})", ("send-files", [GLib.Variant("as", paths)], {})),
                    Gio.DBusCallFlags.NONE,
                    -1,
                    None,
                )
            except Exception as e:
                print(f"Packet: {e}", file=sys.stderr)


        class PacketMenuProvider(GObject.GObject, Nemo.MenuProvider):
            def on_activate(self, menu, files):
                send_files([f.get_location().get_path() for f in files])

            def get_file_items(self, window, files):
                if not files or any(f.is_directory() for f in files):
                    return []
                item = Nemo.MenuItem(name="PacketMenuProvider::SendFiles", label="Send with Packet", icon="io.github.nozwock.Packet")
                item.connect("activate", self.on_activate, files)
                return [item]

            def get_background_items(self, window, file):
                return []
      '';

      ".local/share/nemo-python/extensions/folder_color.py".text = ''
        import os
        import gi
        gi.require_version("Gio", "2.0")
        gi.require_version("GObject", "2.0")
        gi.require_version("Nemo", "3.0")
        from gi.repository import Gio, GObject, Nemo


        PLACES = "${papirusPlaces}"

        COLORS = [
            ("red", "Red"),
            ("carmine", "Carmine"),
            ("deeporange", "Deep orange"),
            ("orange", "Orange"),
            ("paleorange", "Pale orange"),
            ("yellow", "Yellow"),
            ("green", "Green"),
            ("teal", "Teal"),
            ("cyan", "Cyan"),
            ("darkcyan", "Dark cyan"),
            ("blue", "Blue"),
            ("indigo", "Indigo"),
            ("nordic", "Nordic"),
            ("bluegrey", "Blue grey"),
            ("violet", "Violet"),
            ("magenta", "Magenta"),
            ("pink", "Pink"),
            ("brown", "Brown"),
            ("palebrown", "Pale brown"),
            ("grey", "Grey"),
            ("black", "Black"),
            ("white", "White"),
        ]


        def apply(folders, color):
            for folder in folders:
                if folder.is_gone():
                    continue
                location = folder.get_location()
                path = location.get_path()
                if color is None:
                    location.set_attribute("metadata::custom-icon", Gio.FileAttributeType.INVALID, None, Gio.FileQueryInfoFlags.NONE, None)
                else:
                    uri = Gio.File.new_for_path(f"{PLACES}/folder-{color}.svg").get_uri()
                    location.set_attribute_string("metadata::custom-icon", uri, Gio.FileQueryInfoFlags.NONE, None)
                st = os.stat(path)
                os.utime(path, ns=(st.st_atime_ns, st.st_mtime_ns))


        class FolderColorMenuProvider(GObject.GObject, Nemo.MenuProvider):
            def get_file_items(self, window, files):
                if not files or not all(f.is_directory() and f.get_uri_scheme() == "file" for f in files):
                    return []
                root = Nemo.MenuItem(name="FolderColor::Root", label="Folder color", icon="folder-red")
                submenu = Nemo.Menu()
                root.set_submenu(submenu)
                for color, label in COLORS:
                    item = Nemo.MenuItem(name=f"FolderColor::{color}", label=label, icon=f"folder-{color}")
                    item.connect("activate", lambda _m, c=color: apply(files, c))
                    submenu.append_item(item)
                reset = Nemo.MenuItem(name="FolderColor::Reset", label="Default", icon="folder")
                reset.connect("activate", lambda _m: apply(files, None))
                submenu.append_item(reset)
                return [root]

            def get_background_items(self, window, file):
                return []
      '';
    };

    activation.nemoDownloadsListView = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      dir="${config.home.homeDirectory}/Downloads"
      if [ -d "$dir" ]; then
        run ${pkgs.glib}/bin/gio set "$dir" metadata::nemo-default-view "OAFIID:Nemo_File_Manager_List_View" || true
        run ${pkgs.glib}/bin/gio set -t unset "$dir" metadata::nemo-list-view-visible-columns || true
      fi
    '';

    packages = [
      # nemo-with-extensions bundles nemo-python into nemo's plugin path so it's actually discovered
      (pkgs.nemo-with-extensions.override {
        extensions = with pkgs; [ nemo-python ];
      })
    ];
  };

  gtk.gtk3.bookmarks = map (dir: "file://${config.home.homeDirectory}/${dir}") [
    "Downloads"
    "Documents"
    "Pictures"
    "Music"
    "Videos"
    "GitHub"
    "nixos-config"
    "Games"
  ];

  xdg.userDirs = {
    enable = true;
    createDirectories = false;
    setSessionVariables = false;
    projects = null;
    publicShare = null;
    templates = null;
  };

  dconf.settings = {
    "org/cinnamon/desktop/applications/terminal" = {
      exec = "kitty";
      exec-arg = "";
    };
    "org/nemo/preferences" = {
      always-use-browser = true;
      close-device-view-on-device-eject = true;
      date-font-choice = "auto-mono";
      date-format = "iso";
      default-folder-viewer = "icon-view";
      default-sort-order = "mtime";
      default-sort-in-reverse-order = true;
      sort-directories-first = false;
      ignore-view-metadata = false;
      last-server-connect-method = 3;
      quick-renames-with-pause-in-between = true;
      show-edit-icon-toolbar = false;
      show-full-path-titles = false;
      show-hidden-files = false;
      show-home-icon-toolbar = true;
      show-new-folder-icon-toolbar = true;
      show-open-in-terminal-toolbar = true;
      show-search-icon-toolbar = true;
      show-show-thumbnails-toolbar = false;
      thumbnail-limit = 10485760;
    };
    "org/nemo/preferences/menu-config" = {
      background-menu-open-as-root = false;
      selection-menu-open-as-root = false;
      selection-menu-open-in-terminal = false;
      selection-menu-scripts = false;
    };
    "org/cinnamon/desktop/privacy" = {
      remember-recent-files = false;
    };
    "org/x/apps/favorites" = {
      list = lib.hm.gvariant.mkEmptyArray lib.hm.gvariant.type.string;
    };
    "org/nemo/list-view" = {
      default-visible-columns = [ "name" "size" "date_modified" ];
      default-column-order = [ "name" "size" "date_modified" ];
    };
    "org/nemo/search" = {
      search-reverse-sort = false;
      search-sort-column = "name";
    };
    "org/nemo/window-state" = {
      maximized = true;
      network-expanded = true;
      side-pane-view = "places";
      sidebar-bookmark-breakpoint = 5;
      sidebar-width = 220;
      start-with-sidebar = true;
    };
  };
}
