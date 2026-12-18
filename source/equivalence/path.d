module equivalence.path;

import std.file;
import std.path;
import std.algorithm;
import std.container;
import std.array;
public import equivalence.rulesfile;

/**
 * Find a migration path between two versions
 */
string[] findMigrationPath(string rulesDir, string fromVer, string toVer) {
    struct Edge {
        string to;
        string file;
    }
    Edge[][string] graph;

    if (!exists(rulesDir)) return [];

    void addEdge(string from, string to, string file) {
        if (auto existing = from in graph) {
            foreach (ref e; *existing) {
                if (e.to == to) {
                    if (ruleFileRank(file) < ruleFileRank(e.file))
                        e.file = file.idup;
                    return;
                }
            }
        }
        graph[from] ~= Edge(to, file.idup);
    }

    foreach (DirEntry entry; dirEntries(rulesDir, SpanMode.depth)) {
        if (!entry.isFile || !isRuleFile(entry.name))
            continue;
        auto base = stripRuleExt(baseName(entry.name));
        auto parts = base.split("-");
        if (parts.length != 2)
            continue;
        addEdge(parts[0], parts[1], entry.name);
        foreach (aliasVer; readEdgeAliases(entry.name)) {
            addEdge(aliasVer, parts[1], entry.name);
            addEdge(parts[0], aliasVer, entry.name);
        }
    }

    string[][string] parent;
    string[][string] parentFile;
    DList!string queue;
    queue.insertBack(fromVer);
    bool[string] visited;
    visited[fromVer] = true;

    while (!queue.empty) {
        auto current = queue.front;
        queue.removeFront();

        if (current == toVer) {
            string[] path;
            auto curr = toVer;
            while (curr != fromVer) {
                path ~= parentFile[curr][0];
                curr = parent[curr][0];
            }
            reverse(path);
            return path;
        }

        if (current in graph) {
            foreach (edge; graph[current]) {
                if (edge.to !in visited) {
                    visited[edge.to] = true;
                    parent[edge.to] ~= current;
                    parentFile[edge.to] ~= edge.file;
                    queue.insertBack(edge.to);
                }
            }
        }
    }

    return [];
}

/**
 * Resolve a filesystem intent for a specific context
 */
private string findIntentFile(string dir, string intent) {
    foreach (ext; [".kdl", ".json5", ".json", ".sdl"]) {
        string candidate = buildPath(dir, intent ~ ext);
        if (exists(candidate))
            return candidate.idup;
    }
    return null;
}

string[] resolveIntent(string rulesDir, string toContext, string intent) {
    string[] contextPath = toContext.split("/");
    string[] bestFiles;
    string globalIntentPath = findIntentFile(rulesDir, intent);
    string defaultGlobalPath = findIntentFile(buildPath(rulesDir, "default"), intent);

    string currentDir = rulesDir;
    foreach (part; contextPath) {
        currentDir = buildPath(currentDir, part);
        string specific = findIntentFile(currentDir, intent);
        string def = findIntentFile(buildPath(currentDir, "default"), intent);
        if (specific.length) bestFiles = [specific];
        else if (def.length) bestFiles = [def];
    }

    if (bestFiles.length == 0) {
        if (globalIntentPath.length) return [globalIntentPath];
        if (defaultGlobalPath.length) return [defaultGlobalPath];
    }
    return bestFiles;
}
