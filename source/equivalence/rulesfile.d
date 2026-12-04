module equivalence.rulesfile;

import std.file : exists, readText;
import std.path : extension;
import std.string : toLower;

import json5;
import kdl;
import sdlang;
import std.json;

/// Strip a rules extension so `1.0-2.0.kdl` yields `1.0-2.0`.
string stripRuleExt(string name) {
    foreach (ext; [".json5", ".json", ".kdl", ".sdl"]) {
        if (name.length > ext.length && name[$ - ext.length .. $].toLower == ext)
            return name[0 .. $ - ext.length];
    }
    return name;
}

/// Lower rank wins when two files describe the same version edge.
int ruleFileRank(string path) {
    auto ext = extension(path).toLower;
    if (ext == ".kdl")
        return 0;
    if (ext == ".json5")
        return 1;
    if (ext == ".json")
        return 2;
    if (ext == ".sdl")
        return 3;
    return 9;
}

bool isRuleFile(string path) {
    return ruleFileRank(path) < 9;
}

/// Version aliases declared inside one edge file.
string[] readEdgeAliases(string rulesPath) {
    if (!exists(rulesPath))
        return [];
    auto ext = extension(rulesPath).toLower;
    try {
        if (ext == ".kdl")
            return aliasesFromKdl(readText(rulesPath));
        if (ext == ".json5" || ext == ".json")
            return aliasesFromJson(parseJSON5(readText(rulesPath)));
        return aliasesFromSdl(parseFile(rulesPath));
    } catch (Exception) {
        return [];
    }
}

private string[] aliasesFromSdl(Tag root) {
    string[] aliases;
    foreach (tag; root.tags) {
        if (tag.name != "ruleset" && tag.name != "rule")
            continue;
        foreach (sub; tag.tags) {
            if (sub.name != "aliases")
                continue;
            foreach (val; sub.values)
                aliases ~= val.get!string;
        }
    }
    return aliases;
}

private string[] aliasesFromKdl(string text) {
    string[] aliases;
    auto doc = parseKdl(text, KdlVersion.v2);
    foreach (node; doc.nodes) {
        if (node.name != "ruleset" && node.name != "rule")
            continue;
        foreach (child; node.children) {
            if (child.name != "aliases")
                continue;
            foreach (arg; child.arguments)
                aliases ~= arg.asString;
        }
    }
    return aliases;
}

private string[] aliasesFromJson(JSONValue root) {
    string[] aliases;
    if (root.type != JSONType.object || "aliases" !in root)
        return aliases;
    if (root["aliases"].type != JSONType.array)
        return aliases;
    foreach (item; root["aliases"].array)
        if (item.type == JSONType.string)
            aliases ~= item.str;
    return aliases;
}
