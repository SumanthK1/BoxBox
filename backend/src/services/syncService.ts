import { JolpicaProvider } from "../providers/jolpicaProvider";
import { OpenF1Provider } from "../providers/openF1Provider";

export class SyncService {
  constructor(
    private readonly jolpicaProvider: JolpicaProvider,
    private readonly openF1Provider: OpenF1Provider,
  ) {}

  async runNightlySync(): Promise<{ ok: true; syncedAt: string; note: string }> {
    void this.jolpicaProvider;
    void this.openF1Provider;

    return {
      ok: true,
      syncedAt: new Date().toISOString(),
      note: "Nightly sync scaffolding created. Provider-to-database persistence is still TODO.",
    };
  }
}
