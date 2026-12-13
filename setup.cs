// Ocean Duo 2.0, Windows installer. Local files only. Targets .NET Framework 4.x.
using System;
using System.IO;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;
using System.Diagnostics;
using System.Security.Cryptography;
using System.Reflection;
using System.Windows.Forms;
using System.Drawing;
using Microsoft.Win32;

static class OceanSetup
{
    const string Game = "DrinkTheOcean.exe";
    static readonly string[] Parts = {"game","steam","items","duo","link","shared","buddy","panel","gate","captain","coral","crew","burger","pigeon","banana","duck","beyond","storm","spectacle","cups","cosmic","drone","arrival","hover"};
    static string FilePart(string part)
    {
        if (part=="arrival" || part=="hover") return part+".wav";
        return part + ((part=="cups" || part=="drone" || part=="cosmic" || part=="captain" || part=="coral" || part=="burger" ||
                        part=="pigeon" || part=="banana" || part=="duck") ? ".glb" : ".gd");
    }

    // Russian-language 2.0 scripts from the upstream release, so this English
    // build can replace or remove them in place.
    static readonly Dictionary<string,string> V20RU = new Dictionary<string,string> {
        { "beyond", "E76104A0E5ECC30ADFA0B11F9C7DE180C0F1BCD2F8ACB19BC058011D65F3FE9D" },
        { "buddy", "8D63DFCF025C94BAE95B96E597365F6C2EBA2F815FAD82BCFD28990AFDA5C8FB" },
        { "duo", "C701D84F6C55CEEDEC2CFF69F3F35A19A910DF7657028DF770DC4B37F09554E1" },
        { "game", "AE58DDA98E690D50751E9A9A424DD1E25DD83E4074654D5820D2B79B4A9992BD" },
        { "gate", "FF41CC0523F70393C82178D52B8C5DDBCCEDCFA6161534EACE1E393732D70BBA" },
        { "link", "AC479CF234C5137A0E582135A1C228E35B481877ED1A387D9C0840254BBEC5FF" },
        { "panel", "6820176BFE647D125140E7024C853E39014F5B59D7CB8EEC68461DDD2C71F652" },
        { "shared", "38A34A1EDFB145F1B4D6065241995704E32D4DFCC7A57C208D8E6EF410DDFF74" }
    };
    // Only replace modules shipped with a known earlier release.
    static readonly Dictionary<string,string> V14 = new Dictionary<string,string> {
        { "arrival", "25208D074BAD0DE8FD5B31D5E148C3407AA49D99A9B970331DB7C07E5658FA9D" },
        { "banana", "8CDBC032E9A5618D52F4BDE778189035C61D51E546F30F243C61BD0E0EEDB11E" },
        { "beyond", "21621FC610BA1245288DEB0ED4BE9FF222A013AAA449A9837CFFC191531DEA1B" },
        { "buddy", "512238ACEE1FF4E3D655D0E6CBEAE48552076EF1AEAF871395558E7E9298FAB5" },
        { "burger", "41F00FC69099F9BCE665FCF2D2CD40EE59AAEDC8AE6ADF9EDA72C68D13B315D2" },
        { "captain", "9A973582FF2588D2F2BFAA95D111FCAEF5A554362574E4DDFC62A78560966619" },
        { "coral", "4260DCDA7D7AC0248AD9EBE10F7CC30F38C7F20EC5C4646118957BC64773E1A5" },
        { "cosmic", "530C11EAD164B02051DD4DC196E7891DE1F7DB100935F2A8E8A95D135BE06AC1" },
        { "crew", "16CD43D2479B00D6E2F54794D51BDF904AB48FD4A5D0F2BE7EE99093DB3CEAA1" },
        { "cups", "2878D6DC2D1B0522085790339CBF04513ABBA84CFC83751F13E60EF84969987C" },
        { "drone", "BE907C129381A7BA07323FF110F4CA05B92993BAFDE742FBA2239F04813985AC" },
        { "duck", "FCAF4770EEDA09B94A212414EBFC01C3E03CCC7AA4AA9EC98DE54AA5414F0A2D" },
        { "duo", "6737E1B088CA06015C0D6FDBE575AA1289ECFAB04A2772DA56B41DE5E9A96746" },
        { "game", "370A6E8484AE2CFEF65DACD2E92B2BE9D31BF1B39D8F2E27697AA6C3532A8827" },
        { "gate", "912DC3F4C73C4B5769F9E022A80AF952BA05B7E319D6830C9BBDF16ABD4A8F09" },
        { "hover", "B4F3E3516AEEB7F6F5DF3FF3DF6D8675104C2C00D1BDE998E7075603A2E8BA53" },
        { "items", "DD25A68BB88212C96BC776C7C59578CD978E480D8194E968B51084C56900A5EE" },
        { "link", "7BA2B299630272A9CAAE61265B8D643A1D8C25AB49D8CF4031388E353215E951" },
        { "panel", "B6215066DC92E8A7B34F8A03BFA07A9B684449FD3D123CDDEA63D2EB0065EAC8" },
        { "pigeon", "69144911899D715A3F709F3687D8B822E4642962D9198E5E827E0B3707FF75E8" },
        { "shared", "CEEE9E0001420829E502F6D66A016575FAD5FFCB5830702159901D23590C87C9" },
        { "spectacle", "9811F140760DEAE0A9630859D4AC3722F714543C3821BD2B29D34D67B150348D" },
        { "steam", "C03AAFF6EBA77DF5B93F149C47C80749146013938389ADC2F3B41ABC57397002" },
        { "storm", "26FBE7EDAA0386523A20E31ECB9B4024A649CEE54694D79A71CF344F9257D2FE" }
    };
    static readonly Dictionary<string,string> V13 = new Dictionary<string,string> {
        { "banana", "8CDBC032E9A5618D52F4BDE778189035C61D51E546F30F243C61BD0E0EEDB11E" },
        { "buddy", "512238ACEE1FF4E3D655D0E6CBEAE48552076EF1AEAF871395558E7E9298FAB5" },
        { "burger", "41F00FC69099F9BCE665FCF2D2CD40EE59AAEDC8AE6ADF9EDA72C68D13B315D2" },
        { "captain", "9A973582FF2588D2F2BFAA95D111FCAEF5A554362574E4DDFC62A78560966619" },
        { "coral", "4260DCDA7D7AC0248AD9EBE10F7CC30F38C7F20EC5C4646118957BC64773E1A5" },
        { "crew", "16CD43D2479B00D6E2F54794D51BDF904AB48FD4A5D0F2BE7EE99093DB3CEAA1" },
        { "duck", "FCAF4770EEDA09B94A212414EBFC01C3E03CCC7AA4AA9EC98DE54AA5414F0A2D" },
        { "duo", "FA70DC4D895A2949939A75D70EB0E063169CC59CDE1D25C862859D1480139113" },
        { "game", "214B727E92291C35759BAD2DA45CC59F54200B9E956BB7DAE33491E7F9746620" },
        { "gate", "454CBEEBC8D53467B3307F680DB3BB29957978D80E37E5EFB0A9A34465C46F02" },
        { "items", "DD25A68BB88212C96BC776C7C59578CD978E480D8194E968B51084C56900A5EE" },
        { "link", "7BA2B299630272A9CAAE61265B8D643A1D8C25AB49D8CF4031388E353215E951" },
        { "panel", "8534CCA1CC9CB7996999B7229CB548B27FA632F9BEFD82A5DC0C92EC88159224" },
        { "pigeon", "69144911899D715A3F709F3687D8B822E4642962D9198E5E827E0B3707FF75E8" },
        { "shared", "188A74CBB36DA736C3521DD14AD85640B87C6CF5362E4C65CD41F74C2E938036" },
        { "steam", "C03AAFF6EBA77DF5B93F149C47C80749146013938389ADC2F3B41ABC57397002" }
    };
    static readonly Dictionary<string,string> V12 = new Dictionary<string,string> {
        { "buddy", "512238ACEE1FF4E3D655D0E6CBEAE48552076EF1AEAF871395558E7E9298FAB5" },
        { "captain", "9A973582FF2588D2F2BFAA95D111FCAEF5A554362574E4DDFC62A78560966619" },
        { "coral", "4260DCDA7D7AC0248AD9EBE10F7CC30F38C7F20EC5C4646118957BC64773E1A5" },
        { "duo", "D12B9D9A186D151728A20C82741DA6E9C31734A258730FB3E4C1A21991A91604" },
        { "game", "214B727E92291C35759BAD2DA45CC59F54200B9E956BB7DAE33491E7F9746620" },
        { "gate", "71A296242FA781DF8020A22F1EC197AE8FDB0DBAF5CDB96ED3F7A7876DFC14DF" },
        { "items", "DD25A68BB88212C96BC776C7C59578CD978E480D8194E968B51084C56900A5EE" },
        { "link", "7BA2B299630272A9CAAE61265B8D643A1D8C25AB49D8CF4031388E353215E951" },
        { "panel", "8534CCA1CC9CB7996999B7229CB548B27FA632F9BEFD82A5DC0C92EC88159224" },
        { "shared", "188A74CBB36DA736C3521DD14AD85640B87C6CF5362E4C65CD41F74C2E938036" },
        { "steam", "C03AAFF6EBA77DF5B93F149C47C80749146013938389ADC2F3B41ABC57397002" }
    };
    static readonly Dictionary<string,string> Previous = new Dictionary<string,string> {
        { "buddy", "AACBB172B2113A417B22C8B91BF5D25E5CD8DF1EB65DB608895CC87CD883EB68" },
        { "duo", "4A62B1E5FDCF64DF3ADA074AE6C17723ED5EFED6A9AB1AF09EA486C920489E60" },
        { "game", "CB81D95DB5B9BE259FA25A88A868913CD20EC86924EA77A71926C2014A99135F" },
        { "gate", "71A296242FA781DF8020A22F1EC197AE8FDB0DBAF5CDB96ED3F7A7876DFC14DF" },
        { "items", "DD25A68BB88212C96BC776C7C59578CD978E480D8194E968B51084C56900A5EE" },
        { "link", "7BA2B299630272A9CAAE61265B8D643A1D8C25AB49D8CF4031388E353215E951" },
        { "panel", "2700D55C1B2D1815B5F69D0A8B7BC89D75925B0DBA00AA6F9C91FB58DF96588F" },
        { "shared", "8D639E564023C6A1665EF95CCF6E54EC2C4B6000779F6A4510E8AC3FBB50262A" },
        { "steam", "C03AAFF6EBA77DF5B93F149C47C80749146013938389ADC2F3B41ABC57397002" }
    };
    static readonly Dictionary<string,string> Legacy = new Dictionary<string,string> {
        { "buddy", "AACBB172B2113A417B22C8B91BF5D25E5CD8DF1EB65DB608895CC87CD883EB68" },
        { "duo", "35E3C623E7D02059627DC782F0DDA9A9B3D38308A98E0366DAB7E48E7FF7E311" },
        { "game", "1EB6BEB040B04870D84A2573E891F9560A6F1E689B09BF51AB2C24F25D6AFC3F" },
        { "items", "DD25A68BB88212C96BC776C7C59578CD978E480D8194E968B51084C56900A5EE" },
        { "link", "235109A41D67FF388308DF1ADECF42759D0BBF184D2445BE7EAD6B71BADCC2E9" },
        { "panel", "0971ABC75E9DCA9E17BC5324E2253F957A66340BE2CBA8416AE932C848F101F1" },
        { "shared", "B1B7E853A8645400FFC2D677E6D8564D0FE62064F055C9D13D551FC106FA4BCE" },
        { "steam", "33B665B7BF263A80C673F38200332C1439A12D96BCE66AFE9AF9894417196DCD" }
    };
    static readonly UTF8Encoding Utf8 = new UTF8Encoding(false);
    public static string FindGame()
    {
        string steam = Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam", "SteamPath", null) as string;
        if (String.IsNullOrEmpty(steam)) steam = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFilesX86),"Steam");
        var paths = new List<string>{steam};
        string lib = Path.Combine(steam,@"steamapps\libraryfolders.vdf");
        if (File.Exists(lib)) {
            foreach (Match m in Regex.Matches(File.ReadAllText(lib),"\"path\"\\s*\"([^\"]+)\"",RegexOptions.IgnoreCase))
                paths.Add(m.Groups[1].Value.Replace(@"\\",@"\"));
        }
        foreach (string path in paths) {
            var dir = Path.Combine(path,@"steamapps\common\Drink the Ocean");
            if (File.Exists(Path.Combine(dir,Game))) return Path.GetFullPath(dir);
        }
        return "";
    }

    static string LegacyConfig(string root)
    {
        string prefix = "*"+Path.Combine(root,"OceanDuo").Replace('\\','/') + "/";
        var sb = new StringBuilder("; Ocean Duo 1.0 / Drink the Ocean 0.5.2\n[autoload]\n");
        string[] entries = {"Game","SteamBridge","Items","Duo"};
        for (int i=0;i<entries.Length;i++)
            sb.Append(entries[i]+"=\""+prefix+Parts[i]+".gd\"\n");
        return sb.ToString();
    }

    static string Config(string root, string version = "2.0")
    {
        string entry = Path.Combine(root,@"OceanDuo\gate.gd").Replace('\\','/');
        return "; Ocean Duo "+version+" / Drink the Ocean"+(version=="2.0" ? "" : " 0.5.3")+"\n[autoload]\nDuo=\"*"+entry+"\"\n";
    }

    static bool IsLegacyFile(string path,string part)
    {
        if ((!V20RU.ContainsKey(part) && !Legacy.ContainsKey(part) && !Previous.ContainsKey(part) && !V12.ContainsKey(part) && !V13.ContainsKey(part) && !V14.ContainsKey(part)) || !File.Exists(path)) return false;
        string digest = Hash(path);
        return (V20RU.ContainsKey(part) && digest==V20RU[part]) ||
               (V14.ContainsKey(part) && digest==V14[part]) ||
               (V13.ContainsKey(part) && digest==V13[part]) ||
               (V12.ContainsKey(part) && digest==V12[part]) ||
               (Legacy.ContainsKey(part) && digest==Legacy[part]) ||
               (Previous.ContainsKey(part) && digest==Previous[part]);
    }

    static string Hash(string path)
    {
        using (var stream = File.OpenRead(path))
        using (var sha = SHA256.Create())
            return BitConverter.ToString(sha.ComputeHash(stream)).Replace("-","");
    }

    static byte[] Resource(string name)
    {
        using (var source = Assembly.GetExecutingAssembly().GetManifestResourceStream(FilePart(name)))
        using (var target = new MemoryStream()) {
            if (source==null) throw new IOException("Missing module "+name);
            source.CopyTo(target);
            return target.ToArray();
        }
    }

    static bool Same(string path, byte[] bytes)
    {
        if (!File.Exists(path) || new FileInfo(path).Length!=bytes.Length) return false;
        byte[] file = File.ReadAllBytes(path);
        for (int i=0;i<file.Length;i++) if (bytes[i]!=file[i]) return false;
        return true;
    }

    static void CheckEntry(string path)
    {
        if ((File.Exists(path) || Directory.Exists(path)) && (File.GetAttributes(path)&FileAttributes.ReparsePoint)!=0)
            throw new IOException("A link was found in the mod folder. Files were left in place.");
    }

    static void WriteNew(string path,byte[] content)
    {
        using (var stream = new FileStream(path,FileMode.CreateNew,FileAccess.Write,FileShare.None))
            stream.Write(content,0,content.Length);
    }

    // A parse error can be mistaken for a graphics crash. Back up only the
    // automatic one-failure record tied to this exact mod path. Never touch
    // explicit graphics choices, other failure history, saves or render.cfg.
    static bool RetireFalseCrash(string root)
    {
        try {
            var profile = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData),
                @"Godot\app_userdata\Drink the Ocean");
            var log = Path.Combine(profile,@"logs\godot.log");
            var state = Path.Combine(profile,"render_state.cfg");
            if (!File.Exists(log) || !File.Exists(state) || new FileInfo(log).Length>65536 ||
                new FileInfo(state).Length>2048) return false;
            CheckEntry(profile);
            CheckEntry(state);
            CheckEntry(log);
            var text = File.ReadAllText(log);
            string origin = root.Replace('\\','/') + "/OceanDuo/game.gd:1";
            if (text.IndexOf(origin,StringComparison.OrdinalIgnoreCase)<0 ||
                !text.Contains("Could not resolve class \"res://scripts/game.gd\"") ||
                !text.Contains("Failed to instantiate an autoload")) return false;
            string marker=File.ReadAllText(state).Replace("\r","").Trim();
            if (!Regex.IsMatch(marker,@"\A\[gpu\]\n+rd=""[^\n""]+""\n+\[fails\]\n+d3d12=1\n+\[attempt\]\n+chain=""d3d12>vulkan""\ntime=[0-9.]+\nfamily=""rd""\ngpu=""[^\n""]+""\z")) return false;
            if (Math.Abs((File.GetLastWriteTimeUtc(state)-File.GetLastWriteTimeUtc(log)).TotalSeconds)>60) return false;
            string backup = state+".OceanDuo-1.0.bak";
            if (File.Exists(backup)) return false;
            File.Move(state,backup);
            return true;
        } catch (IOException) { return false; }
          catch (UnauthorizedAccessException) { return false; }
    }

    public static string Apply(string directory, bool remove)
    {
        if (String.IsNullOrWhiteSpace(directory))
            throw new IOException("Choose the folder that contains DrinkTheOcean.exe.");
        string root = Path.GetFullPath(directory.Trim().Trim('"')).TrimEnd('\\','/');
        string exe = Path.Combine(root,Game);
        if (!File.Exists(exe))
            throw new IOException("Select the folder where DrinkTheOcean.exe is located.");
        if (Process.GetProcessesByName("DrinkTheOcean").Length!=0)
            throw new IOException("Close Drink the Ocean first, then try again.");
        string cfg = Path.Combine(root,"override.cfg");
        string mod = Path.Combine(root,"OceanDuo");
        CheckEntry(cfg);
        CheckEntry(mod);
        foreach (var part in Parts) CheckEntry(Path.Combine(mod,FilePart(part)));
        byte[] config = Utf8.GetBytes(Config(root));
        bool active = Same(cfg,config);
        bool from10 = Same(cfg,Utf8.GetBytes(LegacyConfig(root)));
        bool legacy = from10 || Same(cfg,Utf8.GetBytes(Config(root,"1.1"))) ||
                      Same(cfg,Utf8.GetBytes(Config(root,"1.2"))) ||
                      Same(cfg,Utf8.GetBytes(Config(root,"1.3"))) ||
                      Same(cfg,Utf8.GetBytes(Config(root,"1.4")));
        if (File.Exists(cfg) && !active && !legacy)
            throw new IOException("override.cfg already exists or was modified. The installer will not overwrite or delete it.");
        if (remove) {
            if (active || legacy) File.Delete(cfg);
            if (Directory.Exists(mod)) {
                foreach (string part in Parts) {
                    var path = Path.Combine(mod,FilePart(part));
                    if (Same(path,Resource(part)) || IsLegacyFile(path,part)) File.Delete(path);
                }
                if (Directory.GetFileSystemEntries(mod).Length==0) Directory.Delete(mod,false);
                else return "Mod disabled. Modified and unrelated files were left in the OceanDuo folder. Your saves are untouched.";
            }
            return "Mod removed. Single-player and co-op saves are untouched.";
        }
        if (!File.Exists(Path.Combine(root,"steam_api64.dll")) ||
            !File.Exists(Path.Combine(root,"libgodotsteam.windows.template_release.x86_64.dll")))
            throw new IOException("Steam libraries for Drink the Ocean were not found. Check the game folder.");
        var changes = new Dictionary<string,byte[]>();
        bool upgrade = legacy;
        foreach (var part in Parts) {
            var file = Path.Combine(mod,FilePart(part));
            byte[] data = Resource(part);
            if (Same(file,data)) continue;
            if (File.Exists(file)) {
                if (!IsLegacyFile(file,part)) throw new IOException("File OceanDuo\\"+FilePart(part)+" was modified. The installer will not replace it.");
                upgrade = true;
            }
            if (Directory.Exists(file)) throw new IOException("A name conflict was found in the mod folder.");
            changes.Add(file,data);
        }
        if (active && changes.Count==0)
            return "Ocean Duo 2.0 is already installed. Launch the game from Steam and press F8 in the menu.";
        // Known old config is taken offline during the change. The new autoload
        // is installed last. Roll back the exact bytes on any write failure.
        var old = new Dictionary<string,byte[]>();
        bool existed = Directory.Exists(mod);
        if (!active && !legacy && File.Exists(cfg)) throw new IOException("override.cfg is already in use.");
        byte[] oldConfig = (active || legacy) ? File.ReadAllBytes(cfg) : null;
        bool detached = false, wroteConfig = false;
        Directory.CreateDirectory(mod);
        try {
            if (oldConfig!=null) {
                File.Delete(cfg);
                detached = true;
            }
            foreach (var kv in changes) {
                string file = kv.Key;
                byte[] original = File.Exists(file) ? File.ReadAllBytes(file) : null;
                if (original!=null) {
                    if (!IsLegacyFile(file,Path.GetFileNameWithoutExtension(file)))
                        throw new IOException("Installation stopped. A file was modified.");
                    File.Delete(file);
                }
                old.Add(file,original);
                WriteNew(file,kv.Value);
                if (!Same(file,kv.Value)) throw new IOException("Could not verify "+file);
            }
            WriteNew(cfg,config);
            wroteConfig = true;
            if (!Same(cfg,config)) throw new IOException("Could not verify the configuration.");
        } catch {
            if (wroteConfig && File.Exists(cfg)) File.Delete(cfg);
            foreach (var change in old) {
                if (File.Exists(change.Key)) File.Delete(change.Key);
                if (change.Value!=null) WriteNew(change.Key,change.Value);
            }
            if (detached && !File.Exists(cfg)) WriteNew(cfg,oldConfig);
            if (!existed && Directory.GetFileSystemEntries(mod).Length==0) Directory.Delete(mod,false);
            throw;
        }
        bool reset = from10 && RetireFalseCrash(root);
        return (upgrade ? "Mod updated to 2.0." : "Ocean Duo 2.0 installed.") + (reset ? " A copy of the previous crash report was saved." : "") + " Launch the game from Steam and press F8 in the main menu.";
    }

    [STAThread]
    static int Main(string[] args)
    {
        if (args.Length>0) {
            try {
                if (args[0]=="--detect") { Console.WriteLine(FindGame()); return 0; }
                if (args.Length!=2 || (args[0]!="--install" && args[0]!="--remove")) return 2;
                Console.WriteLine(Apply(args[1],args[0]=="--remove"));
                return 0;
            } catch (Exception e) { Console.Error.WriteLine(e.Message); return 1; }
        }
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new OceanWindow());
        return 0;
    }
}

sealed class OceanWindow : Form
{
    readonly Color Mint = Color.FromArgb(96,237,207);
    readonly Color Ink = Color.FromArgb(9,44,67);
    readonly Color Sun = Color.FromArgb(255,218,99);
    readonly TextBox path = new TextBox();
    readonly Label message = new Label();

    public OceanWindow()
    {
        Text = "Ocean Duo  •  Setup";
        Font = new Font("Segoe UI", 10.5f);
        StartPosition = FormStartPosition.CenterScreen;
        AutoScaleMode = AutoScaleMode.Dpi;
        ClientSize = new Size(642,416);
        FormBorderStyle = FormBorderStyle.FixedDialog;
        MaximizeBox = false;
        BackColor = Ink;
        ForeColor = Color.White;
        Line("OCEAN  DUO     /     2.0",27,19,12,Mint,30);
        Line("An Ocean for Four",24,47,24,Color.White,55);
        Line("Drink the Ocean    •    Steam  •  2–4 players    •    Windows x64",28,103,10,Mint,28);
        Line("Game folder",28,153,11,Color.White,27);
        path.SetBounds(30,184,464,31);
        Controls.Add(path);
        ActionButton("Browse",503,181,108,34,Mint,delegate {
            using (var picker = new OpenFileDialog()) {
                picker.Title = "Locate DrinkTheOcean.exe";
                picker.Filter = "Drink the Ocean|DrinkTheOcean.exe";
                if (picker.ShowDialog(this)==DialogResult.OK) path.Text=Path.GetDirectoryName(picker.FileName);
            }
        });
        ActionButton("Install / update",30,238,281,49,Sun,delegate { Run(false); });
        ActionButton("Uninstall mod",326,238,285,49,Mint,delegate { Run(true); });
        message.SetBounds(29,306,579,92);
        message.ForeColor = Color.White;
        message.Text = "Close the game first. Versions 1.0–1.4 can be updated without uninstalling. On launch, the mod checks compatibility with the game. Everyone must have the same game and mod versions.";
        Controls.Add(message);
        try { path.Text=OceanSetup.FindGame(); }
        catch { message.Text = "Click “Browse” and find the game file in your Steam library."; }
    }
    void Line(string text,int x,int y,int size,Color color,int height)
    {
        var label = new Label {Text=text,ForeColor=color,Font=new Font("Segoe UI",size,FontStyle.Bold)};
        label.SetBounds(x,y,590,height);
        Controls.Add(label);
    }
    void ActionButton(string text,int x,int y,int w,int h,Color fill, EventHandler callback)
    {
        var b = new Button {Text=text,BackColor=fill,ForeColor=Ink,FlatStyle=FlatStyle.Flat,
                Font=new Font("Segoe UI",11,FontStyle.Bold),Cursor=Cursors.Hand};
        b.FlatAppearance.BorderSize=0;
        b.SetBounds(x,y,w,h);
        b.Click+=callback;
        Controls.Add(b);
    }
    void Run(bool remove)
    {
        try {
            UseWaitCursor = true;
            message.ForeColor = Mint;
            message.Text = OceanSetup.Apply(path.Text,remove);
        }
        catch (Exception e) { message.ForeColor = Sun; message.Text = e.Message; }
        finally { UseWaitCursor = false; }
    }
}
