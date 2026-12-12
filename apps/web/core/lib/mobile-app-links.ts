/**
 * The two files that let the mobile app open this site's emailed links
 * (`/reset-password?token=`, `/verify-email?token=`) when it is installed:
 * Android's Digital Asset Links and Apple's app-site-association.
 *
 * Both are built from server env and are absent (404) until configured, so a
 * deployment without a mobile app advertises nothing. A link still works
 * without them: it opens this website, which has the same pages.
 *
 * Keep {@link MOBILE_APP_LINK_PATHS} in step with the mobile app's
 * `AppRoutes.linkPaths`, its Android intent filter and its iOS entitlement.
 */

export const MOBILE_APP_LINK_PATHS = ["/reset-password", "/verify-email"] as const

/** Comma-separated env value to a trimmed list without empty entries. */
export function parseList(value: string | undefined): string[] {
	return (value ?? "")
		.split(",")
		.map(item => item.trim())
		.filter(item => item.length > 0)
}

const ANDROID_PACKAGE = /^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$/
// SHA-256 of the signing certificate, as `keytool` and Play Console print it.
const SHA256_FINGERPRINT = /^([0-9A-F]{2}:){31}[0-9A-F]{2}$/
// <10-character Team ID>.<bundle id>
const IOS_APP_ID = /^[A-Z0-9]{10}\.[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$/

/**
 * `/.well-known/assetlinks.json`, or `null` when unconfigured.
 *
 * Every package is paired with every fingerprint: list the Play app-signing
 * key (Play Console, App integrity) and, for builds installed outside Play,
 * your upload or debug key. Malformed entries are dropped rather than
 * published, because Android rejects the whole file on one bad statement.
 */
export function buildAssetLinks(input: {
	packages: string | undefined
	fingerprints: string | undefined
}): unknown[] | null {
	const packages = parseList(input.packages).filter(p => ANDROID_PACKAGE.test(p))
	const fingerprints = parseList(input.fingerprints)
		.map(f => f.toUpperCase())
		.filter(f => SHA256_FINGERPRINT.test(f))
	if (packages.length === 0 || fingerprints.length === 0) return null

	return packages.map(packageName => ({
		relation: ["delegate_permission/common.handle_all_urls"],
		target: {
			namespace: "android_app",
			package_name: packageName,
			sha256_cert_fingerprints: fingerprints,
		},
	}))
}

/** `/.well-known/apple-app-site-association`, or `null` when unconfigured. */
export function buildAppleAppSiteAssociation(input: {
	appIds: string | undefined
}): Record<string, unknown> | null {
	const appIDs = parseList(input.appIds).filter(id => IOS_APP_ID.test(id))
	if (appIDs.length === 0) return null

	return {
		applinks: {
			details: [
				{
					appIDs,
					// Exact paths; any query string (the token) is allowed.
					components: MOBILE_APP_LINK_PATHS.map(path => ({ "/": path })),
				},
			],
		},
	}
}

/**
 * The JSON response both routes send. No redirect, no extension: Apple and
 * Google fetch these directly and reject anything else. Cached for an hour,
 * since the platforms re-fetch on their own schedule anyway.
 */
export function appLinksResponse(body: unknown): Response {
	if (body === null) return new Response(null, { status: 404 })
	return Response.json(body, {
		headers: { "Cache-Control": "public, max-age=3600" },
	})
}
