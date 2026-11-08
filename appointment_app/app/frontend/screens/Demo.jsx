import React from 'react';
import { usePage } from '../usePage';
import { Frame } from '../ui';

export default function Demo() {
  const page = usePage('/demo');
  return (
    <Frame title="Reset demo" page={page} area="demo">
      <section className="panel">
        <p>
          Replace demo messages, replies, and follow-ups with the original examples.
        </p>
        <button
          className="danger"
          disabled={page.busy || !page.data}
          onClick={() => page.submit('/demo', { action_name: 'reset' })}
        >
          Reset demo
        </button>
      </section>
    </Frame>
  );
}
