import { z } from "zod"

/**
 * A plain release version such as 1.4.0: the form pubspec.yaml uses before
 * its +build suffix, and the one the app compares against.
 */
export const appVersionFromEnv = z
	.string()
	.regex(/^\d+\.\d+\.\d+$/, "Expected a version like 1.4.0")

/** Store listing the app opens. HTTPS only: the app hands it to the OS as is. */
export const storeUrlFromEnv = z.url({ protocol: /^https$/ })
