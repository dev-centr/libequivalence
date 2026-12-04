module equivalence.engine;

import std.stdio;
import std.file;
import std.path;
import std.regex;
import std.array;
import std.algorithm;
import std.uni;
import std.string : toLower;
import sdlang;
import kdl;
import json5;
import std.json;

struct Rule {
    string type;
    string target;
    string replacement;
    string message;
}

struct Finding {
    string type;
    string message;
}

class RuleEngine {
    Rule[] rules;
    Finding[][string] findings;
    string currentRepo;

    void loadRules(string rulesPath) {
        if (!exists(rulesPath)) {
            throw new Exception("Rules file not found: " ~ rulesPath);
        }
        auto ext = extension(rulesPath).toLower;
        try {
            if (ext == ".kdl")
                loadKdl(readText(rulesPath));
            else if (ext == ".json5" || ext == ".json")
                loadJson(parseJSON5(readText(rulesPath)));
            else
                loadSdlTags(parseFile(rulesPath));
        } catch (Exception e) {
            throw new Exception("Error parsing rules (" ~ ext ~ "): " ~ e.msg);
        }
    }

    private void loadSdlTags(Tag root) {
        foreach (tag; root.tags) {
            if (tag.name == "repo" && tag.values.length)
                currentRepo = tag.values[0].get!string;
            if (tag.name == "ruleset" || tag.name == "rule") {
                foreach (ruleTag; tag.tags)
                    addTagRule(ruleTag.name, ruleTag);
            }
        }
    }

    private void addTagRule(string type, Tag ruleTag) {
        if (type == "aliases" || type == "repo")
            return;
        Rule r;
        r.type = type;
        if (type == "replace" || type == "regex") {
            r.target = ruleTag.values[0].get!string;
            r.replacement = ruleTag.values[1].get!string;
        } else if (type == "warn" || type == "note") {
            r.target = ruleTag.values[0].get!string;
            r.message = ruleTag.values[1].get!string;
        } else
            return;
        rules ~= r;
    }

    private void loadKdl(string text) {
        auto doc = parseKdl(text, KdlVersion.v2);
        foreach (node; doc.nodes) {
            if (node.name == "repo" && node.arguments.length)
                currentRepo = node.arguments[0].asString;
            if (node.name == "ruleset" || node.name == "rule") {
                foreach (child; node.children)
                    addArgRule(child.name, child.arguments);
            }
        }
    }

    private void addArgRule(string type, const KdlValue[] args) {
        if (type == "aliases" || type == "repo")
            return;
        Rule r;
        r.type = type;
        if ((type == "replace" || type == "regex") && args.length >= 2) {
            r.target = args[0].asString;
            r.replacement = args[1].asString;
        } else if ((type == "warn" || type == "note") && args.length >= 2) {
            r.target = args[0].asString;
            r.message = args[1].asString;
        } else
            return;
        rules ~= r;
    }

    private void loadJson(JSONValue root) {
        if (root.type != JSONType.object)
            throw new Exception("rules document must be an object");
        if ("repo" in root && root["repo"].type == JSONType.string)
            currentRepo = root["repo"].str;
        if ("rules" !in root || root["rules"].type != JSONType.array)
            return;
        foreach (rule; root["rules"].array)
            addJsonRule(rule);
    }

    private void addJsonRule(JSONValue rule) {
        if (rule.type != JSONType.object)
            return;
        if ("type" in rule && rule["type"].type == JSONType.string) {
            auto type = rule["type"].str;
            Rule r;
            r.type = type;
            if (type == "replace" || type == "regex") {
                r.target = rule["target"].str;
                r.replacement = rule["replacement"].str;
            } else if (type == "warn" || type == "note") {
                r.target = rule["target"].str;
                r.message = rule["message"].str;
            } else
                return;
            rules ~= r;
            return;
        }
        foreach (type; ["replace", "regex", "warn", "note"]) {
            if (type in rule && rule[type].type == JSONType.array && rule[type].array.length >= 2) {
                Rule r;
                r.type = type;
                r.target = rule[type].array[0].str;
                if (type == "warn" || type == "note")
                    r.message = rule[type].array[1].str;
                else
                    r.replacement = rule[type].array[1].str;
                rules ~= r;
                return;
            }
        }
    }

    void parseRules(string content) {
        try {
            Tag root = parseSource(content);
            foreach (tag; root.tags) {
                if (tag.name == "repo") {
                    currentRepo = tag.values[0].get!string;
                }
                if (tag.name == "ruleset" || tag.name == "rule") {
                    foreach (ruleTag; tag.tags) {
                        Rule r;
                        r.type = ruleTag.name;
                        if (r.type == "replace" || r.type == "regex") {
                            r.target = ruleTag.values[0].get!string;
                            r.replacement = ruleTag.values[1].get!string;
                        } else if (r.type == "warn" || r.type == "note") {
                            r.target = ruleTag.values[0].get!string;
                            r.message = ruleTag.values[1].get!string;
                        } else if (r.type == "aliases") {
                            continue;
                        }
                        rules ~= r;
                    }
                }
            }
        } catch (Exception e) {
            throw new Exception("Error parsing SDL rules: " ~ e.msg);
        }
    }

    string applyRules(string content, string fileName = "default") {
        foreach (rule; rules) {
            if (rule.type == "replace") {
                content = content.replace(rule.target, rule.replacement);
            } else if (rule.type == "regex") {
                auto re = regex(rule.target);
                content = replaceAll(content, re, rule.replacement);
            } else if (rule.type == "warn" || rule.type == "note") {
                if (content.canFind(rule.target)) {
                    findings[fileName] ~= Finding(rule.type.toUpper(), rule.message);
                }
            }
        }
        return content;
    }

    void clearFindings() {
        findings = null;
    }
}

unittest {
    import std.file : mkdirRecurse, rmdirRecurse, tempDir, write;
    import std.path : buildPath;
    import equivalence.path : findMigrationPath;
    auto dir = buildPath(tempDir(), "libequivalence-rules-fmt");
    if (exists(dir))
        rmdirRecurse(dir);
    mkdirRecurse(dir);
    scope (exit) rmdirRecurse(dir);
    write(buildPath(dir, "1-2.kdl"), `ruleset "1 to 2" {
    aliases "1.0"
    replace "old" "new"
}
`);
    write(buildPath(dir, "2-3.json5"), `{
    // comment and trailing comma are JSON5
    aliases: ["2.0",],
    rules: [
        { replace: ["new", "newer"] },
    ],
}
`);
    auto path = findMigrationPath(dir, "1.0", "3");
    assert(path.length == 2);
    auto engine = new RuleEngine();
    foreach (f; path)
        engine.loadRules(f);
    assert(engine.rules.length == 2);
    assert(engine.rules[0].target == "old");
    assert(engine.rules[1].replacement == "newer");
    assert(engine.applyRules("old") == "newer");
}
