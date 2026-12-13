import { z } from "zod"

// ============================================================================
// SCHEMAS
// ============================================================================

/**
 * Release policy for one store. Every field is nullable: a platform the
 * operator has not configured reads as "no policy", and the app carries on.
 */
export const PlatformVersionPolicySchema = z.object({
	/** Builds below this version must update before they can be used. */
	minimumVersion: z.string().nullable(),
	/** Newest published version. Builds below it are offered an optional update. */
	latestVersion: z.string().nullable(),
	/** Store listing the app opens when the user chooses to update. */
	storeUrl: z.string().nullable(),
})

export const MobileVersionPolicySchema = z.object({
	android: PlatformVersionPolicySchema,
	ios: PlatformVersionPolicySchema,
})

export type PlatformVersionPolicy = z.infer<typeof PlatformVersionPolicySchema>
export type MobileVersionPolicy = z.infer<typeof MobileVersionPolicySchema>
