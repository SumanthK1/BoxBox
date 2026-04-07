export class HttpRequestError extends Error {
  constructor(
    public readonly statusCode: number,
    public readonly url: string,
  ) {
    super(`Request failed with status ${statusCode} for ${url}`);
    this.name = "HttpRequestError";
  }
}

export async function getJson<T>(url: string, init?: RequestInit): Promise<T> {
  const response = tryFetch(url, init);

  return response.then(async (resolved) => {
    if (!resolved.ok) {
      throw new HttpRequestError(resolved.status, url);
    }

    return (await resolved.json()) as T;
  });
}

async function tryFetch(url: string, init?: RequestInit): Promise<Response> {
  if (typeof fetch !== "function") {
    throw new Error("Global fetch is not available in this runtime.");
  }

  return fetch(url, init);
}
