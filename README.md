<div align="center">

# Decentralized Raffle Protocol

A decentralized raffle protocol powered by Ethereum smart contracts.

</div>

<details open>
<summary>🇬🇧 English</summary>

## Overview

Decentralized Raffle Protocol is a decentralized raffle system built on Ethereum. Participants join the prize pool by paying a ticket fee in ETH. At the end of each draw interval, a winner is selected through verifiable randomness and receives the accumulated prize pool.

The protocol uses Chainlink VRF for random number generation and Chainlink Automation to trigger the draw process.

## How It Works

1. Participants join the pool by paying the required ticket fee.
2. The contract checks whether the pool is active and the draw interval has elapsed.
3. Chainlink Automation triggers the draw process.
4. Chainlink VRF provides a verifiable random number to select a winner.
5. The winner receives the prize pool, and the protocol resets for the next round.

## Core Features

- ETH-based participation and prize distribution.
- Verifiable winner selection using Chainlink VRF.
- Automated draw execution with Chainlink Automation.
- Configurable ticket fees and draw intervals.
- Pool status and participant tracking.

## Technology Stack

Solidity · Foundry · Chainlink VRF · Chainlink Automation

</details>

<details>
<summary>🇹🇷 Türkçe</summary>

## Proje Hakkında

Decentralized Raffle Protocol, Ethereum üzerinde çalışan merkeziyetsiz bir çekiliş sistemidir. Katılımcılar belirlenen ETH bilet ücretini ödeyerek ödül havuzuna katılır. Her çekiliş süresinin sonunda doğrulanabilir rastgelelik kullanılarak bir kazanan belirlenir ve biriken ödül havuzu kazanana aktarılır.

Protokol, rastgele sayı üretimi için Chainlink VRF, çekiliş sürecini otomatik olarak başlatmak için ise Chainlink Automation kullanır.

## Nasıl Çalışır?

1. Katılımcılar gerekli bilet ücretini ödeyerek havuza katılır.
2. Kontrat, havuzun aktif olup olmadığını ve çekiliş süresinin dolup dolmadığını kontrol eder.
3. Chainlink Automation çekiliş sürecini başlatır.
4. Chainlink VRF, kazananı belirlemek için doğrulanabilir bir rastgele sayı sağlar.
5. Kazanan ödül havuzunu alır ve protokol bir sonraki çekiliş için sıfırlanır.

## Temel Özellikler

- ETH ile katılım ve ödül dağıtımı.
- Chainlink VRF ile doğrulanabilir kazanan seçimi.
- Chainlink Automation ile otomatik çekiliş.
- Yapılandırılabilir bilet ücretleri ve çekiliş aralıkları.
- Havuz durumu ve katılımcı takibi.

## Teknoloji Yığını

Solidity · Foundry · Chainlink VRF · Chainlink Automation

</details>
