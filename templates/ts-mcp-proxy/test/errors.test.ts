import { describe, expect, it } from 'vitest';

import { describeError } from '../src/errors.js';

describe('describeError', () => {
    it('keeps only the message and the code of an error', () => {
        const error = Object.assign(new Error('spawn mcp-server ENOENT'), {
            code: 'ENOENT',
            detail: 'not for the log',
        });

        expect(describeError(error)).toEqual({ message: 'spawn mcp-server ENOENT', code: 'ENOENT' });
    });

    it('leaves the code out when the error has none', () => {
        expect(describeError(new Error('Connection closed'))).toEqual({ message: 'Connection closed' });
    });

    it('turns a value that is not an error into a message', () => {
        expect(describeError('request timed out')).toEqual({ message: 'request timed out' });
    });
});
