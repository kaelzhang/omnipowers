# Glossary Format — CONTEXT.md

> Normative keywords — MUST, MUST NOT, REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL — are used as defined in BCP 14 (RFC 2119, RFC 8174), and only when capitalized.

## Structure

```md
# {Project or Context Name}

{One or two sentences: what this context is and why it exists.}

## Language

**Order**:
A customer's confirmed request for goods, priced and ready to fulfill.
_Avoid_: purchase, transaction

**Invoice**:
A request for payment sent to a customer after delivery.
_Avoid_: bill, payment request

## Relationships

- A **Customer** places many **Orders**
- An **Order** yields one **Invoice** after delivery
```

## Rules

- Writing a glossary entry → the definition MUST state what the term *is* in one or two sentences (never how it is implemented or where it lives in code), pick one canonical term when synonyms compete, and list displaced words on `_Avoid_`.
- Writing the glossary → it MUST NOT contain specs, requirements, decision history, implementation details, TODOs, or generic programming/infrastructure terms (timeout, retry, cache, queue).
- Natural term clusters emerge → you MAY group entries under subheadings.

## Multi-Context Repositories

Bounded contexts — independent sub-domains where the same word carries distinct valid meanings.

```md
# Context Map

## Contexts
- [Ordering](./src/ordering/CONTEXT.md) — receives and tracks customer orders
- [Billing](./src/billing/CONTEXT.md) — generates invoices and processes payments

## Relationships
- **Ordering → Billing**: Ordering emits `OrderPlaced` events; Billing consumes them
```

- Before a second bounded context exists → you MUST NOT introduce a multi-context map.
