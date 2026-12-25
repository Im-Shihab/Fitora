# Fitora prompt documentation

prANTO · Developer 3 (database, ORM and API) · 25 December 2026

## About this record

These prompts were used with Claude while building Fitora's data layer. **Original** is what was sent. **Refined** is an improved rewrite prepared afterwards with Claude's help; it was not sent during development.

## 1. Project context

**Original:** a long shared brief (your first message; paste the full text here if your course needs it).

**Refined:**

> You are the AI development assistant for Fitora, a fashion e-commerce platform built by a team of four students. Core features are a 3D product viewer, an AI smart wishlist and a personalized product feed. It also needs authentication with customer and admin/seller roles, search and filters, cart, checkout, order tracking, inventory management and support messaging. It must be responsive, secure, fast and maintainable. Work within the agreed architecture and stack, respect each developer's responsibilities, keep secrets in environment variables, never present a fake integration as working, and document setup. The goal is one integrated platform.

**Result:** set the scope, team roles and rules.

## 2. Role definition

**Original:** a long attached brief defining the database, ORM and API role (paste the full text here if needed).

**Refined:**

> Act as my senior database architect, ORM specialist, API engineer and mentor. I own the schema, ORM models, migrations, data access, API contracts, routes and validation. The backend developer owns business logic, authentication, payments, messaging services and recommendations. First inspect the repository and stack, then propose the architecture, ER diagram and API plan. Work in six milestones. For each implementation, explain its purpose, file location, dependencies, testing and how teammates will use it. Do not generate everything at once.

**Result:** a Milestone 1 architecture draft and ER diagram.

## 3. PostgreSQL schema

**Original:** "Okay now give me postgresql code with proper index and connection for a fast and efficient db"

**Refined:**

> Write the PostgreSQL schema for Fitora based on the approved design. Include constraints, indexes that match common queries, and a pooled connection module that reads credentials from environment variables. Test it and explain why each index improves performance.

**Result:** a 20-table schema and connection pool.

## 4. Supabase and Prisma

**Original:** "I want to create the database and api in supabase and orm with prisma give me code and what should I do step by step"

**Refined:**

> Set up Fitora's database on Supabase with Prisma as the ORM. Provide the schema, migrations, connection setup and initial REST endpoints with validation and consistent errors. Give numbered setup steps and state what has and has not been tested.

**Result:** an Express and Prisma project with product and wishlist routes.

## 5. Planning the API scope

**Original:** "Should I add everything in fitora api?"

**Refined:**

> Which endpoints should I build now and which later? Prioritize them by dependency and show where I need to coordinate with the backend developer.

**Result:** an ordered build plan.

## 6. Using an existing database

**Original:** "I already created the db in supabase so can you modify the api that way" and "give me the modified zip of fiitora api too"

**Refined:**

> My tables already exist in Supabase. Adapt the Prisma project to use them without recreating or losing data, give me the updated ZIP, and list the exact commands to run.

**Result:** an updated project with a baseline command.

## 7. Debugging and verification

The originals here were mostly pasted output with no question.

| Original | Refined | Outcome |
| --- | --- | --- |
| Pasted "Route not found" JSON | The API returns this error. Explain the cause and fix. | Opened a valid route |
| Pasted app.ts | Review this file and tell me why the base path returns 404. | Added a status route |
| "npm run dev" | How do I run the development server, and what output should I expect? | Run steps |
| Pasted status "ok" JSON | The status route works. How do I test the database connection? | Tested /products |
| "how do I open it" | How do I open this endpoint in a browser? | Browser steps |
| "It's saying this site can't be reached" | The browser cannot reach localhost. Help me diagnose it. | Server checks |
| Pasted empty product list | The request succeeds but returns no data. How do I add a test product? | Sample SQL |
| Pasted product list with Denim Jacket | Confirm what this result proves and what to do next. | Data path confirmed |

## 8. Review and delivery

| Original | Refined | Outcome |
| --- | --- | --- |
| "So what work have I done till now?" | Summarize my progress, separating verified work from untested and pending work. | Progress summary |
| "So api integration, db integration and orm integration is done?" | State the status of database, ORM and API integration, with evidence for each. | Status table |
| "give me the git commands to add everything I have worked on to github" | Give me safe Git commands to push my work on a feature branch without committing secrets. | Git commands |
| "Give me a doc of all the prompt I have used till now for prompt documentation.(Refine the prompt a little so that it sounds I have worked on it)" | Compile my prompts into a document showing each original, a refined version and the outcome. | This document |
| "give me the doc in a format supported in vs" | Export the prompt documentation as a Markdown file that opens in VS Code. | Markdown file |

## What I learned

Add two or three points in your own words, for example about giving context, defining a role or pasting exact errors.
