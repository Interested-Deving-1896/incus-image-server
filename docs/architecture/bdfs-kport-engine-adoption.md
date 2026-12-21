# BDFS and KPort architecture adoption

## Decision and scope

Incus Image Server adopts the **contracts and integration surfaces** of
[Btrfs Dwarfs Framework (BDFS)](https://github.com/Interested-Deving-1896/btrfs-dwarfs-framework)
and [KPort](https://github.com/Interested-Deving-1896/KPort). It does not absorb,
vendor, fork, or replace either implementation.

The purpose is to make Incus Image Server a predictable **artifact intake,
Incus-format adaptation, metadata, simplestreams, and distribution component**
within the wider OS build system.

The machine-readable consumer declaration is
[`config/engine-adoption-contract.json`](../../config/engine-adoption-contract.json).
Its shape is described by
[`schemas/engine-adoption-contract.schema.json`](../../schemas/engine-adoption-contract.schema.json).

## Ownership boundaries

| Project | Authoritative responsibility | Incus Image Server consumes |
|---|---|---|
| BDFS | OS build lifecycle and family backends; filesystem/workspace composition; artifact manifests, integrity, provenance, and import/export policy | Qualified OS artifacts and their immutable source/build/provenance metadata |
| KPort | KDE package definitions, package/repository metadata, overlays, channels, USE flags, and CPU/GPU/NPU compatibility requirements | A resolved package-set declaration and the resulting package-layer/build metadata; it does not execute arbitrary pacscripts during image intake |
| Incus Engine Subsystem (IES) | Cross-project component registry, identities, compatibility matrix, shared integration contracts, and end-to-end compatibility validation | The authoritative component identity and target compatibility declaration |
| Incus Image Server | Image intake, archive/format validation, Incus image adaptation, metadata, simplestreams indexing, storage and controlled distribution | Qualified inputs from the upstream owners |
| Incus | Runtime, image consumption, instance lifecycle, and host-level execution | Published images through the configured Incus image source |

BDFS and KPort remain independently versioned providers. IES remains the
cross-component architecture authority; its `components.yml` registry already
identifies Incus Image Server as the image infrastructure component.

## Intended data flow

```text
KPort package definitions / overlays / channel + hardware constraints
                              |
                              v
               resolved package-set declaration
                              |
                              v
BDFS OS build engine + selected distro/family backend
  - composes the OS/userspace and selected package set
  - creates immutable artifacts and provenance
                              |
                              v
             BDFS artifact manifest + artifact
                              |
                              v
IES component/target compatibility validation
                              |
                              v
Incus Image Server (read-only intake and verification)
  - validate source, target, architecture, digest and provenance
  - inspect archive safety and supported image format
  - adapt qualified artifact to Incus image metadata/layout
  - generate simplestreams metadata/index entries
                              |
                 explicit publication gate
                              |
                              v
                     Incus image source
                              |
                              v
                    Incus runtime/instances
```

The KPort package-set selection is an input to the BDFS build lifecycle. It is
not a second OS image builder inside Incus Image Server. The BDFS
`integrations/incus-os` scripts are useful provider-side integration
references, but Incus Image Server must not invoke their import/update
operations as part of discovery or validation.

## Contract requirements

### BDFS artifact handoff

The provider-facing adapter must map a BDFS artifact into a versioned
consumer-neutral manifest containing, at minimum:

- immutable source repository and revision;
- build recipe/backend identity and build invocation identity;
- target OS/family, architecture, and intended Incus target (container or VM);
- artifact name, media/archive format, size, and SHA-256 digest;
- build timestamp and provenance/attestation reference;
- validation state and any compatibility constraints.

The current BDFS repository contains BDFS-specific filesystem/profile schemas
and an IncusOS integration. This consumer contract is a mapping layer, not a
claim that those existing schemas already define this complete image-server
handoff. Provider conformance must be agreed and tested with BDFS before the
adapter is considered production-ready.

### KPort package-set handoff

The KPort-facing adapter must preserve:

- KPort repository/overlay identity and immutable revision;
- package name, version, category, channel, and license;
- source and package checksums where available;
- dependency and selected USE-flag state;
- architecture and CPU/GPU/NPU minimum requirements when declared;
- package build/output identity and provenance.

KPort's pacscripts remain executable build inputs owned by KPort's build
pipeline. Incus Image Server consumes resolved package-set metadata and
qualified BDFS outputs; it does not run untrusted package scripts while
resolving releases, validating artifacts, or publishing images.

### IES compatibility handoff

IES `components.yml` is the authoritative component registry. The integration
must use its component identity and compatibility declarations rather than
maintaining a competing registry in this repository. Cross-repository
compatibility checks should be coordinated with IES.

## Safety and lifecycle rules

1. Discovery and manifest inspection are offline/read-only.
2. Intake must reject missing or mutable source revisions, unsupported
   architectures/targets, digest mismatches, unsafe archives, and missing
   required provenance.
3. No provider build, package installation, import, update, storage mutation,
   image upload, index mutation, or publication is triggered by validation.
4. Any future import or storage write is a separately reviewed operation.
5. Simplestreams/index publication and downstream mirror propagation remain
   explicitly gated; a passing CI job is not publication authorization.
6. Credentials are not embedded in manifests, fixtures, or build metadata.

## Delivery phases

1. **Consumer contract (this change):** document boundaries, add a versioned
   machine-readable adoption declaration, and validate it offline.
2. **Provider conformance:** agree on exact BDFS artifact-manifest fields and
   KPort package-set export fields; pin provider revisions and publish
   fixtures from the owning repositories.
3. **Read-only adapters:** add fixture-backed BDFS, KPort, and IES resolvers
   that normalize metadata without executing provider code or changing state.
4. **Build integration:** connect the KPort package-set declaration to the
   BDFS OS build engine and carry the resulting provenance through to Incus
   Image Server. Keep distro-specific build engines in their owning projects.
5. **Incus adaptation:** validate and adapt qualified artifacts for Incus
   container/VM image formats, metadata, and simplestreams.
6. **End-to-end verification:** run producer-to-consumer fixtures and
   non-publishing integration tests across BDFS, KPort, IES, and Incus Image
   Server. Enable actual storage/import/publication only through their
   separate authorization gates.

## Non-goals

- Moving BDFS or KPort source code into Incus Image Server.
- Reimplementing BDFS filesystem/build engines or KPort package management.
- Making Incus Image Server the owner of distro build recipes.
- Treating the KPort repository as an unrestricted package execution source.
- Automatically importing artifacts, updating live images, publishing
  simplestreams indexes, deploying, or propagating mirrors.
