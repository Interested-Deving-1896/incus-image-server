# BDFS Artifact Ingestion Contract

## Role

incus-image-server is the downstream Incus image delivery layer. It is not
the canonical OS-family build engine. BDFS owns source resolution, build
execution, artifact verification and provenance. The image server consumes
an explicitly approved BDFS artifact and produces a separate Incus image
record.

## Intended flow

1. Receive a BDFS artifact reference and its signed or otherwise verified
   provenance manifest through a future versioned adapter.
2. Validate artifact digest, source/recipe identity, target tuple, license
   metadata and expected output format.
3. Wrap or transform the artifact only when the requested Incus image format
   requires it; record transformation tool/version and input/output digests.
4. Ingest the result and create Incus image metadata.
5. Serve the image through simplestreams only after separate publication
   authorization.

The server must not silently rebuild the OS, change source revisions, or
replace the BDFS provenance record. The image-server image record and
publication receipt are separate from the BDFS build manifest.

## ChromiumOS

The dedicated source/recipe project is
[chromiumos-stage3](https://github.com/Interested-Deving-1896/chromiumos-stage3).
BDFS is intended to execute that recipe through its ChromiumOS family backend
after pinning the ChromiumOS manifest, release, kernel/toolchain, board,
recipe commit and patch set.

This repository already has a ChromiumOS stage3 workflow and wrapper-image
path. These are integration candidates to reconcile with the dedicated
stage3 repository. Do not run both as competing authoritative builds or
treat a wrapper artifact as proof of source-build qualification. The existing
workflow must be reviewed for source pinning, output contract, artifact
checksums, release authorization and board coverage before it is adopted by
the BDFS orchestration path.

## Separation of evidence and authorization

Keep these stages distinct: BDFS build, artifact verification, image
wrapping, ingestion, IES integration qualification, publication, mirror
replication, Incus import, boot and guest runtime tests.

A build or ingest request must not implicitly publish a release, replicate
mirrors, deploy an image, or alter a production image channel. Publication
and mirror operations require their own explicit policy and authorization.

## Current status

This document defines the intended integration boundary. It does not claim
that a BDFS adapter, artifact-ingestion endpoint, provenance verifier or
end-to-end BDFS-to-Incus workflow is implemented. Existing workflows remain
unchanged until their inputs, permissions, outputs and authorization gates
have been reviewed and tested.
