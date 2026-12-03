import { PuppeteerCrawler, purgeDefaultStorages } from '@crawlee/puppeteer';
import { beforeAll, describe, expect, it } from 'vitest';

import { router } from '../src/routes.js';

describe('PuppeteerCrawler', () => {
    beforeAll(async () => {
        await purgeDefaultStorages();
    });

    it('should crawl and push data to dataset', async () => {
        const crawler = new PuppeteerCrawler({
            maxRequestsPerCrawl: 10,
            requestHandler: router,
        });

        await crawler.run(['https://apify.com']);

        expect(crawler.statistics.state.requestsSucceeded).toBeGreaterThanOrEqual(10);

        const { items } = await crawler.getData();
        expect(items.length).toBeGreaterThan(0);
        expect(items[0].url).toBeDefined();
        expect(items[0].title).toBeDefined();
    }, 60_000);
});
