import { appLinksResponse, buildAssetLinks } from "@/core/lib/mobile-app-links"
import { env } from "@/env"

/**
 * Android App Links verification for the mobile app. 404 until
 * MOBILE_ANDROID_PACKAGES and MOBILE_ANDROID_SHA256_FINGERPRINTS are set.
 * See core/lib/mobile-app-links.ts.
 */
export const dynamic = "force-dynamic"

export function GET(): Response {
	return appLinksResponse(
		buildAssetLinks({
			packages: env.MOBILE_ANDROID_PACKAGES,
			fingerprints: env.MOBILE_ANDROID_SHA256_FINGERPRINTS,
		})
	)
}
