import { useEffect, useState } from "react";
import { search, type SearchItem } from "./api";

export default function App() {
  const [q, setQ] = useState("");
  const [env, setEnv] = useState("");
  const [rtype, setRtype] = useState("");
  const [rows, setRows] = useState<SearchItem[]>([]);
  const [loading, setLoading] = useState(false);

  async function run() {
    setLoading(true);
    try {
      const data = await search({
        q: q || undefined,
        environment: env || undefined,
        resource_type: rtype || undefined,
      });
      setRows(data);
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => { run(); }, []);

  return (
    <div style={{ padding: 24, maxWidth: 1100, margin: "0 auto", fontFamily: "Inter, system-ui, sans-serif" }}>
      <h1>DB Inventory Search (Postgres FTS)</h1>
      <div style={{ display: "flex", gap: 8, margin: "16px 0" }}>
        <input
          placeholder="Search (postgres, example, db.t3.medium…)"
          value={q}
          onChange={e=>setQ(e.target.value)}
          style={{ flex: 1, padding: 8 }}
        />
        <select value={env} onChange={e=>setEnv(e.target.value)}>
          <option value="">All envs</option>
          <option>dev</option>
          <option>stage</option>
          <option>prod</option>
        </select>
        <select value={rtype} onChange={e=>setRtype(e.target.value)}>
          <option value="">All types</option>
          <option value="relational_db_instance">relational_db_instance</option>
          <option value="relational_db_cluster">relational_db_cluster</option>
          <option value="relational_db">relational_db</option>
        </select>
        <button onClick={run} disabled={loading}>{loading ? "Searching..." : "Search"}</button>
      </div>

      <table width="100%" cellPadding={8} style={{ borderCollapse: "collapse" }}>
        <thead>
          <tr>
            <th align="left">Match</th>
            <th align="left">Env</th>
            <th align="left">Type</th>
            <th align="left">App</th>
            <th align="left">Updated</th>
          </tr>
        </thead>
        <tbody>
          {rows.map(r => (
            <tr key={r.id} style={{ borderTop: "1px solid #eee" }}>
              <td dangerouslySetInnerHTML={{ __html: r.hit_name || r.resource_name }} />
              <td>{r.environment}</td>
              <td>{r.resource_type}</td>
              <td>{r.app_name}</td>
              <td>{r.last_updated ? new Date(r.last_updated).toLocaleString() : ""}</td>
            </tr>
          ))}
          {rows.length === 0 && !loading && (
            <tr><td colSpan={5} style={{ opacity: 0.6 }}>No results</td></tr>
          )}
        </tbody>
      </table>
    </div>
  );
}
