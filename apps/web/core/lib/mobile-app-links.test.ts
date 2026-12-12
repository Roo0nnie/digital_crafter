import { describe, expect, it } from "vitest"

import {
	appLinksResponse,
	buildAppleAppSiteAssociation,
	buildAssetLinks,
	MOBILE_APP_LINK_PATHS,
	parseList,
} from "./mobile-app-links"

const FINGERPRINT = Array.from({ length: 32 }, () => "AB").join(":")

describe("parseList", () => {
	it("trims and drops empty entries", () => {
		expect(parseList(" a , b,, ")).toEqual(["a", "b"])
		expect(parseList(undefined)).toEqual([])
	})
})

describe("buildAssetLinks", () => {
	it("is absent until both packages and fingerprints are set", () => {
		expect(buildAssetLinks({ packages: undefined, fingerprints: FINGERPRINT })).toBeNull()
		expect(buildAssetLinks({ packages: "com.acme.shop", fingerprints: "" })).toBeNull()
	})

	it("pairs every package with every fingerprint", () => {
		const links = buildAssetLinks({
			packages: "com.acme.shop, com.acme.shop.staging",
			fingerprints: FINGERPRINT.toLowerCase(),
		})

		expect(links).toEqual([
			{
				relation: ["delegate_permission/common.handle_all_urls"],
				target: {
					namespace: "android_app",
					package_name: "com.acme.shop",
					sha256_cert_fingerprints: [FINGERPRINT],
				},
			},
			{
				relation: ["delegate_permission/common.handle_all_urls"],
				target: {
					namespace: "android_app",
					package_name: "com.acme.shop.staging",
					sha256_cert_fingerprints: [FINGERPRINT],
				},
			},
		])
	})

	it("drops malformed entries instead of publishing them", () => {
		const links = buildAssetLinks({
			packages: "com.acme.shop,Not A Package",
			fingerprints: `${FINGERPRINT},AB:CD`,
		})

		expect(links).toHaveLength(1)
		expect(JSON.stringify(links)).not.toContain("AB:CD\"")
	})
})

describe("buildAppleAppSiteAssociation", () => {
	it("is absent until an app id is set", () => {
		expect(buildAppleAppSiteAssociation({ appIds: undefined })).toBeNull()
		expect(buildAppleAppSiteAssociation({ appIds: "com.acme.shop" })).toBeNull()
	})

	it("claims exactly the emailed-link paths", () => {
		expect(buildAppleAppSiteAssociation({ appIds: "ABCDE12345.com.acme.shop" })).toEqual({
			applinks: {
				details: [
					{
						appIDs: ["ABCDE12345.com.acme.shop"],
						components: [{ "/": "/reset-password" }, { "/": "/verify-email" }],
					},
				],
			},
		})
	})

	it("the paths are the web pages the auth emails link to", () => {
		expect(MOBILE_APP_LINK_PATHS).toEqual(["/reset-password", "/verify-email"])
	})
})

describe("appLinksResponse", () => {
	it("404s when unconfigured", () => {
		expect(appLinksResponse(null).status).toBe(404)
	})

	it("serves JSON directly", async () => {
		const response = appLinksResponse({ a: 1 })
		expect(response.status).toBe(200)
		expect(response.headers.get("content-type")).toContain("application/json")
		await expect(response.json()).resolves.toEqual({ a: 1 })
	})
})
