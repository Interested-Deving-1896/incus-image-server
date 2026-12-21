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

This repository already has a second stage3 implementation under
`unified-image-server/chromiumos-stage3`, a ChromiumOS build workflow and a
wrapper-image path. The nested builder selects R146, while the standalone
`Interested-Deving-1896/chromiumos-stage3` script currently selects R144.
The wrapper resolves `reven` releases from `sebanc/chromiumos-stage3` and
non-`reven` releases from `OSPF1896/incus-image-server`; it does not
currently consume releases from the standalone
`Interested-Deving-1896/chromiumos-stage3` repository.

Treat the standalone repository as the proposed canonical owned recipe for
BDFS, but do not silently change the image-server's current release sources.
First compare board configs, overlays, patches, output contracts, licensing
and existing release consumers. Then migrate or retire the duplicate in a
separately reviewed change. Do not run both as competing authoritative builds
or treat a wrapper artifact as proof of stage3 build qualification.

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
