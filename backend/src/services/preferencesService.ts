import { getSupabaseAdminClient } from "../db/supabase";
import type { UserPreferencesDto } from "../types/contracts";
import { ApiError } from "../utils/apiError";

const inMemoryPreferences = new Map<string, UserPreferencesDto>();

interface UserPreferencesRow {
  device_install_id: string;
  favorite_driver_id: string | null;
  favorite_team_id: string | null;
  preferred_timezone: string | null;
}

export class PreferencesService {
  async getByDeviceInstallId(deviceInstallId: string): Promise<UserPreferencesDto | null> {
    const supabase = getSupabaseAdminClient();
    const normalizedDeviceInstallId = deviceInstallId.trim();

    if (!supabase) {
      // Local development can still exercise the preferences contract before Supabase is
      // configured. This fallback is intentionally ephemeral and should not be relied on
      // for deployed environments.
      console.warn(
        `[PreferencesService] Supabase is not configured. Falling back to in-memory preferences for "${normalizedDeviceInstallId}".`,
      );
      return inMemoryPreferences.get(normalizedDeviceInstallId) ?? null;
    }

    const { data, error } = await supabase
      .from("user_preferences")
      .select("device_install_id, favorite_driver_id, favorite_team_id, preferred_timezone")
      .eq("device_install_id", normalizedDeviceInstallId)
      .maybeSingle();

    if (error) {
      console.error(
        `[PreferencesService] Failed to fetch preferences for "${normalizedDeviceInstallId}" from Supabase.`,
        error,
      );
      throw new ApiError(
        "Preferences persistence is currently unavailable.",
        503,
        "PREFERENCES_PERSISTENCE_UNAVAILABLE",
      );
    }

    if (!data) {
      console.info(
        `[PreferencesService] No stored preferences found for "${normalizedDeviceInstallId}" in Supabase.`,
      );
      return null;
    }

    console.info(
      `[PreferencesService] Loaded preferences for "${normalizedDeviceInstallId}" from Supabase.`,
    );
    return this.mapRowToDto(data as UserPreferencesRow);
  }

  async upsert(preferences: UserPreferencesDto): Promise<UserPreferencesDto> {
    const normalizedPreferences = this.normalizePreferences(preferences);

    const supabase = getSupabaseAdminClient();

    if (!supabase) {
      console.warn(
        `[PreferencesService] Supabase is not configured. Persisting "${normalizedPreferences.deviceInstallId}" in memory only.`,
      );
      inMemoryPreferences.set(normalizedPreferences.deviceInstallId, normalizedPreferences);
      return normalizedPreferences;
    }

    const { data, error } = await supabase
      .from("user_preferences")
      .upsert(
        {
          device_install_id: normalizedPreferences.deviceInstallId,
          favorite_driver_id: normalizedPreferences.favoriteDriverId ?? null,
          favorite_team_id: normalizedPreferences.favoriteTeamId ?? null,
          preferred_timezone: normalizedPreferences.preferredTimezone ?? null,
        },
        {
          onConflict: "device_install_id",
        },
      )
      .select("device_install_id, favorite_driver_id, favorite_team_id, preferred_timezone")
      .single();

    if (error) {
      console.error(
        `[PreferencesService] Failed to persist preferences for "${normalizedPreferences.deviceInstallId}" to Supabase.`,
        error,
      );
      throw new ApiError(
        "Preferences could not be saved right now.",
        503,
        "PREFERENCES_PERSISTENCE_UNAVAILABLE",
      );
    }

    console.info(
      `[PreferencesService] Persisted preferences for "${normalizedPreferences.deviceInstallId}" to Supabase.`,
    );
    return this.mapRowToDto(data as UserPreferencesRow);
  }

  private mapRowToDto(row: UserPreferencesRow): UserPreferencesDto {
    return {
      deviceInstallId: row.device_install_id,
      favoriteDriverId: row.favorite_driver_id ?? undefined,
      favoriteTeamId: row.favorite_team_id ?? undefined,
      preferredTimezone: row.preferred_timezone ?? undefined,
    };
  }

  private normalizePreferences(preferences: UserPreferencesDto): UserPreferencesDto {
    return {
      deviceInstallId: preferences.deviceInstallId.trim(),
      favoriteDriverId: this.normalizeOptionalString(preferences.favoriteDriverId),
      favoriteTeamId: this.normalizeOptionalString(preferences.favoriteTeamId),
      preferredTimezone: this.normalizeOptionalString(preferences.preferredTimezone),
    };
  }

  private normalizeOptionalString(value?: string): string | undefined {
    const trimmed = value?.trim();
    return trimmed ? trimmed : undefined;
  }
}
