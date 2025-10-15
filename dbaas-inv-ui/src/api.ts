import axios from "axios";
const API = import.meta.env.VITE_API_URL ?? "http://localhost:3000";
export type SearchItem = {
  id: string;
  resource_name: string;
  environment: string;
  provider: string;
  resource_type: string;
  app_name: string;
  last_updated: string | null;
  deleted: boolean | null;
  hit_name?: string;
};
export async function search(params: { q?: string; environment?: string; resource_type?: string; limit?: number }) {
  const res = await axios.get<SearchItem[]>(`${API}/api/v1/search`, { params });
  return res.data;
}
